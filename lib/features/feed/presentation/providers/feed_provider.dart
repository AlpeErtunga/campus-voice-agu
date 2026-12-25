import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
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

final forumRepositoryProvider = Provider<ForumRepository>((ref) {
  return SupabaseForumRepository();
});

final selectedCategoryProvider = StateProvider<String>((ref) {
  return ForumCategories.all;
});

final feedSortOrderProvider = StateProvider<FeedSortOrder>((ref) {
  return FeedSortOrder.newest;
});

class FeedNotifier extends AsyncNotifier<List<ForumMessage>> {
  ForumRepository get _repository => ref.read(forumRepositoryProvider);
  Timer? _realtimeDebounce;
  DateTime? _lastSubmissionAt;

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
      sub.cancel();
    });

    return _repository.getMessages();
  }

  Future<void> _refreshSilently() async {
    try {
      final fresh = await _repository.getMessages();
      state = AsyncData(fresh);
    } catch (_) {
      // Keep existing state if a background Realtime refresh fails.
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.getMessages());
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
  }) async {
    final updated = await _repository.updateMessageStatus(
      messageId: messageId,
      status: status,
    );
    _replaceMessage(updated);
  }

  Future<void> reportMessage(String messageId) async {
    _requireVerifiedAgu();
    final updated = await _repository.reportMessage(messageId);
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

  Future<void> reportComment({
    required String messageId,
    required String commentId,
  }) async {
    _requireVerifiedAgu();
    final updated = await _repository.reportComment(
      messageId: messageId,
      commentId: commentId,
    );
    _replaceMessage(updated);
  }

  Future<void> deleteComment({
    required String messageId,
    required String commentId,
  }) async {
    final updated = await _repository.deleteComment(
      messageId: messageId,
      commentId: commentId,
    );
    _replaceMessage(updated);
  }

  Future<void> deleteMessage(String messageId) async {
    await _repository.deleteMessage(messageId);
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(
      current.where((m) => m.id != messageId).toList(),
    );
  }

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

  return feedAsync.whenData((messages) {
    final list = selectedCategory == ForumCategories.all
        ? List<ForumMessage>.from(messages)
        : messages.where((m) => m.category == selectedCategory).toList();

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
