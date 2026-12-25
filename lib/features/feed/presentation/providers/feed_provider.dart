import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/forum_repository.dart';
import '../../data/supabase_forum_repository.dart';
import '../../domain/models/forum_message.dart';

enum FeedSortOrder { newest, top }

class CooldownActiveException implements Exception {
  final int remainingSeconds;
  const CooldownActiveException(this.remainingSeconds);
}

final postCooldownProvider = Provider<Duration>((ref) {
  return const Duration(seconds: 10);
});

final undoDeleteDurationProvider = Provider<Duration>((ref) {
  return const Duration(seconds: 3);
});

final forumRepositoryProvider = Provider<ForumRepository>((ref) {
  return SupabaseForumRepository();
});

final selectedCategoryProvider = StateProvider<String>((ref) {
  return ForumCategories.all;
});

final feedSortOrderProvider = StateProvider<FeedSortOrder>((ref) {
  return FeedSortOrder.newest;
});

final searchQueryProvider = StateProvider<String>((ref) => '');

const int kDefaultFeedPageSize = 20;

final visiblePostLimitProvider = StateProvider<int>((ref) {
  return kDefaultFeedPageSize;
});

class BookmarksNotifier extends Notifier<Set<String>> {
  static const String _prefsKey = 'bookmarked_post_ids';
  bool _loaded = false;

  @override
  Set<String> build() {
    if (!_loaded) {
      _loaded = true;
      _loadFromPrefs();
    }
    return const <String>{};
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final ids = prefs.getStringList(_prefsKey);
    if (ids != null) {
      state = ids.toSet();
    }
  }

  Future<void> toggle(String postId) async {
    final next = Set<String>.from(state);
    if (!next.remove(postId)) {
      next.add(postId);
    }
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefsKey, next.toList());
  }
}

final bookmarksProvider =
    NotifierProvider<BookmarksNotifier, Set<String>>(BookmarksNotifier.new);

class _PendingMessageDelete {
  final ForumMessage message;
  final int index;
  final Timer timer;

  const _PendingMessageDelete({
    required this.message,
    required this.index,
    required this.timer,
  });
}

class _PendingCommentDelete {
  final String messageId;
  final List<ForumComment> previousComments;
  final Timer timer;

  const _PendingCommentDelete({
    required this.messageId,
    required this.previousComments,
    required this.timer,
  });
}

class FeedNotifier extends AsyncNotifier<List<ForumMessage>> {
  ForumRepository get _repository => ref.read(forumRepositoryProvider);
  Timer? _realtimeDebounce;
  DateTime? _lastSubmissionAt;
  final Map<String, _PendingMessageDelete> _pendingMessageDeletes = {};
  final Map<String, _PendingCommentDelete> _pendingCommentDeletes = {};

  void _requireVerifiedAgu() {
    final user = ref.read(currentUserProvider);
    if (!user.isVerifiedAgu) {
      throw const VerificationRequiredException();
    }
  }

  void _checkCooldown() {
    if (ref.read(currentUserProvider).isAdmin) return;
    final cooldown = ref.read(postCooldownProvider);
    if (cooldown <= Duration.zero || _lastSubmissionAt == null) return;
    final elapsed = DateTime.now().difference(_lastSubmissionAt!);
    if (elapsed < cooldown) {
      final remaining = (cooldown - elapsed).inSeconds + 1;
      throw CooldownActiveException(remaining);
    }
  }

  void _markSubmitted() {
    _lastSubmissionAt = DateTime.now();
  }

  @override
  Future<List<ForumMessage>> build() async {
    // Re-fetch when the signed-in user changes so userVote & isReported stay accurate.
    ref.watch(authProvider.select((s) => s.user.id));

    final sub = _repository.changes.listen((_) {
      _realtimeDebounce?.cancel();
      _realtimeDebounce = Timer(const Duration(milliseconds: 250), () {
        _refreshSilently();
      });
    });

    ref.onDispose(() {
      _realtimeDebounce?.cancel();
      for (final p in _pendingMessageDeletes.values) {
        p.timer.cancel();
      }
      _pendingMessageDeletes.clear();
      for (final p in _pendingCommentDeletes.values) {
        p.timer.cancel();
      }
      _pendingCommentDeletes.clear();
      sub.cancel();
    });

    return _repository.getMessages();
  }

  List<ForumMessage> _applyPendingDeletes(List<ForumMessage> messages) {
    var result = messages;
    if (_pendingMessageDeletes.isNotEmpty) {
      result = result
          .where((m) => !_pendingMessageDeletes.containsKey(m.id))
          .toList();
    }
    if (_pendingCommentDeletes.isNotEmpty) {
      final hiddenCommentIds = _pendingCommentDeletes.keys.toSet();
      result = result.map((m) {
        final hasHidden = _pendingCommentDeletes.values
            .any((entry) => entry.messageId == m.id);
        if (!hasHidden) return m;
        var updatedComments = m.comments;
        for (final id in hiddenCommentIds) {
          updatedComments = _removeCommentFromTree(updatedComments, id);
        }
        return m.copyWith(comments: updatedComments);
      }).toList();
    }
    return result;
  }

  Future<void> _refreshSilently() async {
    try {
      final fresh = await _repository.getMessages();
      state = AsyncData(_applyPendingDeletes(fresh));
    } catch (_) {
      // Keep existing state if a background Realtime refresh fails.
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final fresh = await _repository.getMessages();
      return _applyPendingDeletes(fresh);
    });
  }

  Future<void> addMessage({
    required String author,
    String authorId = '',
    bool authorIsVerified = false,
    required String category,
    required String title,
    required String content,
    PendingAttachment? attachment,
  }) async {
    _requireVerifiedAgu();
    _checkCooldown();
    final newMessage = await _repository.addMessage(
      author: author,
      authorId: authorId,
      authorIsVerified: authorIsVerified,
      category: category,
      title: title,
      content: content,
      attachment: attachment,
    );
    _markSubmitted();
    final current = state.valueOrNull ?? [];
    state = AsyncData([newMessage, ...current]);
  }

  Future<void> voteMessage({
    required String messageId,
    required int vote,
  }) async {
    _requireVerifiedAgu();
    final previous = state.valueOrNull;
    if (previous != null) {
      // Optimistic UI update
      state = AsyncData(
        previous.map((m) {
          if (m.id != messageId) return m;
          final nextVote = m.userVote == vote ? 0 : vote;
          final delta = nextVote - m.userVote;
          return m.copyWith(
            userVote: nextVote,
            score: m.score + delta,
          );
        }).toList(),
      );
    }

    try {
      final updated = await _repository.voteMessage(
        messageId: messageId,
        vote: vote,
      );
      _replaceMessage(updated);
    } catch (_) {
      if (previous != null) {
        state = AsyncData(previous);
      }
      rethrow;
    }
  }

  Future<void> updateMessageStatus({
    required String messageId,
    required String status,
    String? statusNote,
  }) async {
    final updated = await _repository.updateMessageStatus(
      messageId: messageId,
      status: status,
      statusNote: statusNote,
    );
    _replaceMessage(updated);
  }

  Future<void> reportMessage(
    String messageId, {
    String reason = 'inappropriate',
  }) async {
    _requireVerifiedAgu();
    final updated = await _repository.reportMessage(
      messageId,
      reason: reason,
    );
    _replaceMessage(updated);
  }

  Future<void> addComment({
    required String messageId,
    required String author,
    String authorId = '',
    bool authorIsVerified = false,
    required String text,
    String? parentCommentId,
  }) async {
    _requireVerifiedAgu();
    _checkCooldown();
    final updated = await _repository.addComment(
      messageId: messageId,
      author: author,
      authorId: authorId,
      authorIsVerified: authorIsVerified,
      text: text,
      parentCommentId: parentCommentId,
    );
    _markSubmitted();
    _replaceMessage(updated);
  }

  Future<void> toggleCommentLike({
    required String messageId,
    required String commentId,
  }) async {
    _requireVerifiedAgu();
    final previous = state.valueOrNull;
    if (previous != null) {
      // Optimistic UI update
      state = AsyncData(
        previous.map((m) {
          if (m.id != messageId) return m;
          return m.copyWith(
            comments: _toggleCommentLikeOptimistic(m.comments, commentId),
          );
        }).toList(),
      );
    }

    try {
      final updated = await _repository.toggleCommentLike(
        messageId: messageId,
        commentId: commentId,
      );
      _replaceMessage(updated);
    } catch (_) {
      if (previous != null) {
        state = AsyncData(previous);
      }
      rethrow;
    }
  }

  List<ForumComment> _toggleCommentLikeOptimistic(
    List<ForumComment> comments,
    String commentId,
  ) {
    return comments.map((c) {
      if (c.id == commentId) {
        final nextLiked = !c.isLiked;
        return c.copyWith(
          isLiked: nextLiked,
          likes: (c.likes + (nextLiked ? 1 : -1)).clamp(0, 1 << 30),
        );
      }
      if (c.replies.isEmpty) return c;
      return c.copyWith(
        replies: _toggleCommentLikeOptimistic(c.replies, commentId),
      );
    }).toList();
  }

  List<ForumComment> _removeCommentFromTree(
    List<ForumComment> comments,
    String commentId,
  ) {
    final result = <ForumComment>[];
    for (final c in comments) {
      if (c.id == commentId) continue;
      if (c.replies.isNotEmpty) {
        result.add(
          c.copyWith(replies: _removeCommentFromTree(c.replies, commentId)),
        );
      } else {
        result.add(c);
      }
    }
    return result;
  }

  Future<void> reportComment({
    required String messageId,
    required String commentId,
    String reason = 'inappropriate',
  }) async {
    _requireVerifiedAgu();
    final updated = await _repository.reportComment(
      messageId: messageId,
      commentId: commentId,
      reason: reason,
    );
    _replaceMessage(updated);
  }

  /// Optimistically hides a post and commits deletion after [undoDeleteDurationProvider]
  /// unless [undoDeleteMessage] is called first.
  void scheduleDeleteMessage(
    String messageId, {
    void Function(Object error)? onError,
  }) {
    final current = state.valueOrNull;
    if (current == null) return;
    final idx = current.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    final target = current[idx];

    _pendingMessageDeletes.remove(messageId)?.timer.cancel();

    state = AsyncData(current.where((m) => m.id != messageId).toList());

    final duration = ref.read(undoDeleteDurationProvider);
    final timer = Timer(duration, () async {
      final pending = _pendingMessageDeletes.remove(messageId);
      if (pending == null) return;
      try {
        await _repository.deleteMessage(messageId);
      } catch (e) {
        _restoreMessage(pending.message, pending.index);
        onError?.call(e);
      }
    });

    _pendingMessageDeletes[messageId] = _PendingMessageDelete(
      message: target,
      index: idx,
      timer: timer,
    );
  }

  void undoDeleteMessage(String messageId) {
    final pending = _pendingMessageDeletes.remove(messageId);
    if (pending == null) return;
    pending.timer.cancel();
    _restoreMessage(pending.message, pending.index);
  }

  void _restoreMessage(ForumMessage message, int index) {
    final current = state.valueOrNull;
    if (current == null) return;
    if (current.any((m) => m.id == message.id)) return;
    final list = List<ForumMessage>.from(current);
    final clamped = index.clamp(0, list.length);
    list.insert(clamped, message);
    state = AsyncData(list);
  }

  /// Optimistically hides a comment (and its replies) and commits deletion after
  /// [undoDeleteDurationProvider] unless [undoDeleteComment] is called first.
  void scheduleDeleteComment({
    required String messageId,
    required String commentId,
    void Function(Object error)? onError,
  }) {
    final current = state.valueOrNull;
    if (current == null) return;
    ForumMessage? targetPost;
    for (final m in current) {
      if (m.id == messageId) {
        targetPost = m;
        break;
      }
    }
    if (targetPost == null) return;

    _pendingCommentDeletes.remove(commentId)?.timer.cancel();

    final previousComments = targetPost.comments;
    final updatedPost = targetPost.copyWith(
      comments: _removeCommentFromTree(previousComments, commentId),
    );
    _replaceMessage(updatedPost);

    final duration = ref.read(undoDeleteDurationProvider);
    final timer = Timer(duration, () async {
      final pending = _pendingCommentDeletes.remove(commentId);
      if (pending == null) return;
      try {
        final fresh = await _repository.deleteComment(
          messageId: messageId,
          commentId: commentId,
        );
        _replaceMessage(fresh);
      } catch (e) {
        _restoreComments(messageId, pending.previousComments);
        onError?.call(e);
      }
    });

    _pendingCommentDeletes[commentId] = _PendingCommentDelete(
      messageId: messageId,
      previousComments: previousComments,
      timer: timer,
    );
  }

  void undoDeleteComment(String commentId) {
    final pending = _pendingCommentDeletes.remove(commentId);
    if (pending == null) return;
    pending.timer.cancel();
    _restoreComments(pending.messageId, pending.previousComments);
  }

  void _restoreComments(String messageId, List<ForumComment> previousComments) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(
      current.map((m) {
        if (m.id != messageId) return m;
        return m.copyWith(comments: previousComments);
      }).toList(),
    );
  }

  Future<void> deleteComment({
    required String messageId,
    required String commentId,
  }) async {
    _pendingCommentDeletes.remove(commentId)?.timer.cancel();
    final updated = await _repository.deleteComment(
      messageId: messageId,
      commentId: commentId,
    );
    _replaceMessage(updated);
  }

  Future<void> deleteMessage(String messageId) async {
    _pendingMessageDeletes.remove(messageId)?.timer.cancel();
    await _repository.deleteMessage(messageId);
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(
      current.where((m) => m.id != messageId).toList(),
    );
  }

  Future<List<ForumReport>> getReports() => _repository.getReports();

  Future<void> dismissReport(String reportId) =>
      _repository.dismissReport(reportId);

  Future<List<ModerationProfile>> getProfiles() => _repository.getProfiles();

  Future<void> setUserBanned({
    required String userId,
    required bool banned,
  }) =>
      _repository.setUserBanned(userId: userId, banned: banned);

  Future<void> loadSampleAguData() async {
    final loaded = await _repository.loadSampleAguData();
    state = AsyncData(loaded);
  }

  Future<void> clearAllData() async {
    await _repository.clearAllData();
    state = const AsyncData([]);
  }

  void _replaceMessage(ForumMessage updated) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(
      current.map((m) => m.id == updated.id ? updated : m).toList(),
    );
  }
}

final feedProvider =
    AsyncNotifierProvider<FeedNotifier, List<ForumMessage>>(FeedNotifier.new);

final filteredFeedProvider = Provider<AsyncValue<List<ForumMessage>>>((ref) {
  final feedAsync = ref.watch(feedProvider);
  final selectedCategory = ref.watch(selectedCategoryProvider);
  final sortOrder = ref.watch(feedSortOrderProvider);
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();

  return feedAsync.whenData((messages) {
    var list = selectedCategory == ForumCategories.all
        ? List<ForumMessage>.from(messages)
        : messages.where((m) => m.category == selectedCategory).toList();

    if (query.isNotEmpty) {
      list = list.where((m) {
        return m.title.toLowerCase().contains(query) ||
            m.content.toLowerCase().contains(query) ||
            m.author.toLowerCase().contains(query) ||
            m.category.toLowerCase().contains(query) ||
            (m.statusNote?.toLowerCase().contains(query) ?? false);
      }).toList();
    }

    if (sortOrder == FeedSortOrder.top) {
      list.sort((a, b) {
        final scoreCompare = b.score.compareTo(a.score);
        if (scoreCompare != 0) return scoreCompare;
        return b.createdAt.compareTo(a.createdAt);
      });
    } else {
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return list;
  });
});

final postByIdProvider = Provider.family<ForumMessage?, String>((ref, id) {
  final messages = ref.watch(feedProvider).valueOrNull;
  if (messages == null) return null;
  for (final m in messages) {
    if (m.id == id) return m;
  }
  return null;
});
