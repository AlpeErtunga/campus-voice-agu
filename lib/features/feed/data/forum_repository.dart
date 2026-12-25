import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/models/forum_message.dart';

class VerificationRequiredException implements Exception {
  const VerificationRequiredException();
}

/// Abstract repository contract so local/mock storage can be swapped for
/// Firebase, Supabase, or a REST API in a single place.
abstract class ForumRepository {
  /// Emits whenever remote data changes (e.g. Supabase Realtime) so the feed
  /// can refresh itself. Local implementations return an empty stream.
  Stream<void> get changes;

  Future<List<ForumMessage>> getMessages();

  Future<ForumMessage> addMessage({
    required String author,
    String authorId = '',
    bool authorIsVerified = false,
    required String category,
    required String title,
    required String content,
    PendingAttachment? attachment,
  });

  Future<ForumMessage> voteMessage({
    required String messageId,
    required int vote, // 1 for upvote, -1 for downvote
  });

  Future<ForumMessage> updateMessageStatus({
    required String messageId,
    required String status,
    String? statusNote,
  });

  Future<ForumMessage> reportMessage(
    String messageId, {
    String reason = 'inappropriate',
  });

  Future<ForumMessage> addComment({
    required String messageId,
    required String author,
    String authorId = '',
    bool authorIsVerified = false,
    required String text,
    String? parentCommentId,
  });

  Future<ForumMessage> toggleCommentLike({
    required String messageId,
    required String commentId,
  });

  Future<ForumMessage> reportComment({
    required String messageId,
    required String commentId,
    String reason = 'inappropriate',
  });

  Future<ForumMessage> deleteComment({
    required String messageId,
    required String commentId,
  });

  Future<void> deleteMessage(String messageId);

  Future<List<ForumReport>> getReports();

  Future<void> dismissReport(String reportId);

  Future<List<ModerationProfile>> getProfiles();

  Future<void> setUserBanned({
    required String userId,
    required bool banned,
  });

  Future<List<ForumMessage>> loadSampleAguData();

  Future<void> clearAllData();
}

List<ForumMessage> defaultSeedMessages() => const [];

List<ForumMessage> aguSampleSeedMessages() {
  final now = DateTime.now();
  return [
    ForumMessage(
      id: 'agu_1',
      author: 'u/AGU_Ogrenci_412',
      authorAvatar: '',
      community: '',
      category: 'Kütüphane',
      status: PostStatuses.inReview,
      title: 'Vize haftası kütüphane 7/24 açık olabilir mi?',
      content:
          'Sınav dönemlerinde akşam 22.00 sonrası çalışma alanı bulmak çok zorlaşıyor. En azından vize ve final haftalarında zemin katın 24 saat açık tutulması çok faydalı olur.',
      createdAt: now.subtract(const Duration(hours: 3)),
      score: 42,
      userVote: 0,
      comments: [
        ForumComment(
          id: 'agu_c1',
          author: 'u/AGU_Ogrenci_108',
          text:
              'Kesinlikle katılıyorum, özellikle grup çalışma odaları akşamları tamamen doluyor.',
          createdAt: now.subtract(const Duration(hours: 2)),
          likes: 11,
          replies: [
            ForumComment(
              id: 'agu_c1_1',
              parentId: 'agu_c1',
              author: 'u/AGU_Ogrenci_412',
              text: 'Güvenlik ve ısıtma açısından sadece A blok zemin kat yeterli olur bence.',
              createdAt: now.subtract(const Duration(hours: 1)),
              likes: 4,
            ),
          ],
        ),
      ],
    ),
    ForumMessage(
      id: 'agu_2',
      author: 'u/AGU_Ogrenci_275',
      authorAvatar: '',
      community: '',
      category: 'Ulaşım/Ring',
      status: PostStatuses.open,
      title: 'Sabah 08:30 ring seferlerinin sıklaştırılması önerisi',
      content:
          'Sabah ilk ders saatinde durakta yoğunluk oluşuyor. 08:15 ve 08:30 arasına ek bir ring seferi konulabilirse derse geç kalmalar azalacaktır.',
      createdAt: now.subtract(const Duration(hours: 7)),
      score: 31,
      userVote: 0,
    ),
    ForumMessage(
      id: 'agu_3',
      author: 'u/AGU_Ogrenci_089',
      authorAvatar: '',
      community: '',
      category: 'Yemekhane',
      status: PostStatuses.resolved,
      title: 'Yemekhanede vejetaryen seçeneklerin haftalık menüde belirtilmesi',
      content:
          'Günlük menü duyurusunda alerjen ve vejetaryen bilgisinin açıkça yazılması herkes için büyük kolaylık sağlar.',
      createdAt: now.subtract(const Duration(days: 1, hours: 4)),
      score: 27,
      userVote: 0,
    ),
    ForumMessage(
      id: 'agu_4',
      author: 'u/AGU_Ogrenci_534',
      authorAvatar: '',
      community: '',
      category: 'Akademik',
      status: PostStatuses.open,
      title: 'Büyük Amfi priz sayısının artırılması',
      content:
          'Uzun blok derslerde dizüstü bilgisayarların şarjı yetmiyor. Arka sıralara uzatma veya masa altı priz eklenmesi mümkün mü?',
      createdAt: now.subtract(const Duration(days: 2)),
      score: 19,
      userVote: 0,
    ),
  ];
}

class MockForumRepository implements ForumRepository {
  final List<ForumMessage> _messages;
  final List<ForumReport> _reports = [];
  final Map<String, ModerationProfile> _profiles = {};
  int _idCounter = 100;

  MockForumRepository({List<ForumMessage>? initialMessages})
      : _messages = List<ForumMessage>.from(
          initialMessages ?? defaultSeedMessages(),
        );

  String _nextId(String prefix) {
    _idCounter++;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
  }

  @override
  Stream<void> get changes => const Stream<void>.empty();

  @override
  Future<List<ForumMessage>> getMessages() async {
    return List<ForumMessage>.unmodifiable(_messages);
  }

  @override
  Future<ForumMessage> addMessage({
    required String author,
    String authorId = '',
    bool authorIsVerified = false,
    required String category,
    required String title,
    required String content,
    PendingAttachment? attachment,
  }) async {
    ForumAttachment? storedAttachment;
    if (attachment != null) {
      final dataUri =
          'data:${attachment.mimeType};base64,${base64Encode(attachment.bytes)}';
      storedAttachment = ForumAttachment(
        url: dataUri,
        name: attachment.name,
        type: attachment.type,
      );
    }

    final newMessage = ForumMessage(
      id: _nextId('msg'),
      authorId: authorId,
      author: author,
      authorIsVerified: authorIsVerified,
      authorAvatar: '',
      community: '',
      category: category,
      status: PostStatuses.open,
      title: title,
      content: content,
      createdAt: DateTime.now(),
      attachment: storedAttachment,
    );
    _messages.insert(0, newMessage);
    return newMessage;
  }

  @override
  Future<ForumMessage> voteMessage({
    required String messageId,
    required int vote,
  }) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) {
      throw StateError('Message $messageId not found');
    }
    final current = _messages[index];
    final nextVote = current.userVote == vote ? 0 : vote;
    final delta = nextVote - current.userVote;
    final updated = current.copyWith(
      userVote: nextVote,
      score: current.score + delta,
    );
    _messages[index] = updated;
    return updated;
  }

  @override
  Future<ForumMessage> updateMessageStatus({
    required String messageId,
    required String status,
    String? statusNote,
  }) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) {
      throw StateError('Message $messageId not found');
    }
    final trimmedNote = statusNote?.trim();
    final updated = _messages[index].copyWith(
      status: status,
      statusNote: (trimmedNote == null || trimmedNote.isEmpty)
          ? null
          : trimmedNote,
      clearStatusNote: trimmedNote == null || trimmedNote.isEmpty,
    );
    _messages[index] = updated;
    return updated;
  }

  @override
  Future<ForumMessage> reportMessage(
    String messageId, {
    String reason = 'inappropriate',
  }) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) {
      throw StateError('Message $messageId not found');
    }
    final current = _messages[index];
    final updated = current.copyWith(isReported: true);
    _messages[index] = updated;
    _reports.insert(
      0,
      ForumReport(
        id: _nextId('rep'),
        targetType: 'post',
        targetId: messageId,
        postId: messageId,
        reporterId: 'local_reporter',
        reporterName: 'u/reporter',
        targetAuthorId: current.authorId,
        targetAuthorName: current.author,
        targetPreview: current.title,
        reason: reason,
        createdAt: DateTime.now(),
      ),
    );
    return updated;
  }

  @override
  Future<ForumMessage> addComment({
    required String messageId,
    required String author,
    String authorId = '',
    bool authorIsVerified = false,
    required String text,
    String? parentCommentId,
  }) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) {
      throw StateError('Message $messageId not found');
    }

    final newComment = ForumComment(
      id: _nextId('cmt'),
      authorId: authorId,
      author: author,
      authorIsVerified: authorIsVerified,
      text: text,
      createdAt: DateTime.now(),
      parentId: parentCommentId,
    );

    final current = _messages[index];
    final List<ForumComment> updatedComments;
    if (parentCommentId == null) {
      updatedComments = [...current.comments, newComment];
    } else {
      updatedComments =
          _insertReply(current.comments, parentCommentId, newComment);
    }

    final updated = current.copyWith(comments: updatedComments);
    _messages[index] = updated;
    return updated;
  }

  @override
  Future<ForumMessage> toggleCommentLike({
    required String messageId,
    required String commentId,
  }) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) {
      throw StateError('Message $messageId not found');
    }
    final current = _messages[index];
    final updatedComments = _mapCommentTree(current.comments, commentId, (c) {
      final nextLiked = !c.isLiked;
      return c.copyWith(
        isLiked: nextLiked,
        likes: c.likes + (nextLiked ? 1 : -1),
      );
    });
    final updated = current.copyWith(comments: updatedComments);
    _messages[index] = updated;
    return updated;
  }

  @override
  Future<ForumMessage> reportComment({
    required String messageId,
    required String commentId,
    String reason = 'inappropriate',
  }) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) {
      throw StateError('Message $messageId not found');
    }
    final current = _messages[index];
    ForumComment? reportedTarget;
    final updatedComments = _mapCommentTree(
      current.comments,
      commentId,
      (c) {
        reportedTarget = c;
        return c.copyWith(isReported: true);
      },
    );
    final updated = current.copyWith(comments: updatedComments);
    _messages[index] = updated;
    _reports.insert(
      0,
      ForumReport(
        id: _nextId('rep'),
        targetType: 'comment',
        targetId: commentId,
        postId: messageId,
        reporterId: 'local_reporter',
        reporterName: 'u/reporter',
        targetAuthorId: reportedTarget?.authorId,
        targetAuthorName: reportedTarget?.author,
        targetPreview: reportedTarget?.text ?? '',
        reason: reason,
        createdAt: DateTime.now(),
      ),
    );
    return updated;
  }

  @override
  Future<List<ForumReport>> getReports() async =>
      List<ForumReport>.unmodifiable(_reports);

  @override
  Future<void> dismissReport(String reportId) async {
    _reports.removeWhere((r) => r.id == reportId);
  }

  @override
  Future<List<ModerationProfile>> getProfiles() async {
    for (final m in _messages) {
      if (m.authorId.isNotEmpty) {
        _profiles.putIfAbsent(
          m.authorId,
          () => ModerationProfile(
            id: m.authorId,
            nickname: m.author,
            role: 'student',
            isVerifiedAgu: m.authorIsVerified,
            isBanned: false,
            avatarColor: m.authorAvatar,
          ),
        );
      }
    }
    return List<ModerationProfile>.unmodifiable(_profiles.values);
  }

  @override
  Future<void> setUserBanned({
    required String userId,
    required bool banned,
  }) async {
    final existing = _profiles[userId];
    if (existing != null) {
      _profiles[userId] = ModerationProfile(
        id: existing.id,
        nickname: existing.nickname,
        role: existing.role,
        isVerifiedAgu: existing.isVerifiedAgu,
        isBanned: banned,
        avatarColor: existing.avatarColor,
      );
    }
  }

  @override
  Future<ForumMessage> deleteComment({
    required String messageId,
    required String commentId,
  }) async {
    final index = _messages.indexWhere((m) => m.id == messageId);
    if (index == -1) {
      throw StateError('Message $messageId not found');
    }
    final current = _messages[index];
    final updatedComments = _deleteCommentInTree(current.comments, commentId);
    final updated = current.copyWith(comments: updatedComments);
    _messages[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteMessage(String messageId) async {
    _messages.removeWhere((m) => m.id == messageId);
  }

  @override
  Future<List<ForumMessage>> loadSampleAguData() async {
    _messages
      ..clear()
      ..addAll(aguSampleSeedMessages());
    return List<ForumMessage>.unmodifiable(_messages);
  }

  @override
  Future<void> clearAllData() async {
    _messages.clear();
  }

  List<ForumComment> _deleteCommentInTree(
    List<ForumComment> comments,
    String commentId,
  ) {
    final result = <ForumComment>[];
    for (final comment in comments) {
      if (comment.id == commentId) {
        continue;
      }
      if (comment.replies.isNotEmpty) {
        result.add(
          comment.copyWith(
            replies: _deleteCommentInTree(comment.replies, commentId),
          ),
        );
      } else {
        result.add(comment);
      }
    }
    return result;
  }

  List<ForumComment> _insertReply(
    List<ForumComment> comments,
    String parentId,
    ForumComment reply,
  ) {
    return comments.map((comment) {
      if (comment.id == parentId) {
        return comment.copyWith(replies: [...comment.replies, reply]);
      }
      if (comment.replies.isEmpty) {
        return comment;
      }
      return comment.copyWith(
        replies: _insertReply(comment.replies, parentId, reply),
      );
    }).toList();
  }

  List<ForumComment> _mapCommentTree(
    List<ForumComment> comments,
    String commentId,
    ForumComment Function(ForumComment) transform,
  ) {
    return comments.map((comment) {
      if (comment.id == commentId) {
        return transform(comment);
      }
      if (comment.replies.isEmpty) {
        return comment;
      }
      return comment.copyWith(
        replies: _mapCommentTree(comment.replies, commentId, transform),
      );
    }).toList();
  }
}

/// Persists forum posts, votes, statuses, reports, and nested comments locally via SharedPreferences.
class LocalForumRepository implements ForumRepository {
  static const String _storageKey = 'forum_messages_v3';

  final MockForumRepository _delegate = MockForumRepository(initialMessages: []);
  bool _initialized = false;

  Future<void> _ensureLoaded() async {
    if (_initialized) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final loaded = decoded
          .map((e) => ForumMessage.fromJson(e as Map<String, dynamic>))
          .toList();
      _delegate._messages
        ..clear()
        ..addAll(loaded);
    } else {
      _delegate._messages
        ..clear()
        ..addAll(defaultSeedMessages());
    }
    _initialized = true;
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _delegate._messages.map((m) => m.toJson()).toList(),
    );
    await prefs.setString(_storageKey, encoded);
  }

  @override
  Stream<void> get changes => const Stream<void>.empty();

  @override
  Future<List<ForumMessage>> getMessages() async {
    await _ensureLoaded();
    return _delegate.getMessages();
  }

  @override
  Future<ForumMessage> addMessage({
    required String author,
    String authorId = '',
    bool authorIsVerified = false,
    required String category,
    required String title,
    required String content,
    PendingAttachment? attachment,
  }) async {
    await _ensureLoaded();
    final msg = await _delegate.addMessage(
      author: author,
      authorId: authorId,
      authorIsVerified: authorIsVerified,
      category: category,
      title: title,
      content: content,
      attachment: attachment,
    );
    await _persist();
    return msg;
  }

  @override
  Future<ForumMessage> voteMessage({
    required String messageId,
    required int vote,
  }) async {
    await _ensureLoaded();
    final msg = await _delegate.voteMessage(messageId: messageId, vote: vote);
    await _persist();
    return msg;
  }

  @override
  Future<ForumMessage> updateMessageStatus({
    required String messageId,
    required String status,
    String? statusNote,
  }) async {
    await _ensureLoaded();
    final msg = await _delegate.updateMessageStatus(
      messageId: messageId,
      status: status,
      statusNote: statusNote,
    );
    await _persist();
    return msg;
  }

  @override
  Future<ForumMessage> reportMessage(
    String messageId, {
    String reason = 'inappropriate',
  }) async {
    await _ensureLoaded();
    final msg = await _delegate.reportMessage(messageId, reason: reason);
    await _persist();
    return msg;
  }

  @override
  Future<ForumMessage> addComment({
    required String messageId,
    required String author,
    String authorId = '',
    bool authorIsVerified = false,
    required String text,
    String? parentCommentId,
  }) async {
    await _ensureLoaded();
    final msg = await _delegate.addComment(
      messageId: messageId,
      author: author,
      authorId: authorId,
      authorIsVerified: authorIsVerified,
      text: text,
      parentCommentId: parentCommentId,
    );
    await _persist();
    return msg;
  }

  @override
  Future<ForumMessage> toggleCommentLike({
    required String messageId,
    required String commentId,
  }) async {
    await _ensureLoaded();
    final msg = await _delegate.toggleCommentLike(
      messageId: messageId,
      commentId: commentId,
    );
    await _persist();
    return msg;
  }

  @override
  Future<ForumMessage> reportComment({
    required String messageId,
    required String commentId,
    String reason = 'inappropriate',
  }) async {
    await _ensureLoaded();
    final msg = await _delegate.reportComment(
      messageId: messageId,
      commentId: commentId,
      reason: reason,
    );
    await _persist();
    return msg;
  }

  @override
  Future<List<ForumReport>> getReports() async {
    await _ensureLoaded();
    return _delegate.getReports();
  }

  @override
  Future<void> dismissReport(String reportId) async {
    await _ensureLoaded();
    await _delegate.dismissReport(reportId);
  }

  @override
  Future<List<ModerationProfile>> getProfiles() async {
    await _ensureLoaded();
    return _delegate.getProfiles();
  }

  @override
  Future<void> setUserBanned({
    required String userId,
    required bool banned,
  }) async {
    await _ensureLoaded();
    await _delegate.setUserBanned(userId: userId, banned: banned);
  }

  @override
  Future<ForumMessage> deleteComment({
    required String messageId,
    required String commentId,
  }) async {
    await _ensureLoaded();
    final msg = await _delegate.deleteComment(
      messageId: messageId,
      commentId: commentId,
    );
    await _persist();
    return msg;
  }

  @override
  Future<void> deleteMessage(String messageId) async {
    await _ensureLoaded();
    await _delegate.deleteMessage(messageId);
    await _persist();
  }

  @override
  Future<List<ForumMessage>> loadSampleAguData() async {
    await _ensureLoaded();
    final list = await _delegate.loadSampleAguData();
    await _persist();
    return list;
  }

  @override
  Future<void> clearAllData() async {
    await _ensureLoaded();
    await _delegate.clearAllData();
    await _persist();
  }
}
