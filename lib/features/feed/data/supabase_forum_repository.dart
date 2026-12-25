import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/models/forum_message.dart';
import 'forum_repository.dart';

/// Cloud implementation backed by Supabase (PostgreSQL + Realtime).
///
/// Expected tables (see `supabase/schema_reference.sql`):
/// - profiles(id, nickname, role, avatar_color)
/// - posts(id, author_id, category, title, content, status, score, created_at)
/// - comments(id, post_id, parent_comment_id, author_id, content, created_at)
/// - post_votes(user_id, post_id, vote_type)   -- a DB trigger keeps posts.score in sync
/// - reports(id, target_type, target_id, reporter_id, reason, created_at)
class SupabaseForumRepository implements ForumRepository {
  SupabaseForumRepository({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;
  SupabaseClient get _client => _clientOverride ?? Supabase.instance.client;

  static const String _attachmentsBucket = 'post-attachments';
  static const String _postColumns =
      'id, author_id, category, title, content, status, status_note, score, created_at, '
      'attachment_url, attachment_name, attachment_type';
  static const String _commentColumns =
      'id, post_id, parent_comment_id, author_id, content, likes, created_at';

  List<ForumMessage> _cache = const [];

  RealtimeChannel? _channel;
  late final StreamController<void> _changesController =
      StreamController<void>.broadcast(
    onListen: _subscribeRealtime,
    onCancel: _unsubscribeRealtime,
  );

  String? get _uid => _client.auth.currentUser?.id;

  String _requireUid() {
    final uid = _uid;
    if (uid == null) {
      throw StateError('Not signed in to Supabase');
    }
    return uid;
  }

  Future<String> _requireVerifiedUid() async {
    final uid = _requireUid();
    final profile = await _client
        .from('profiles')
        .select('is_verified_agu')
        .eq('id', uid)
        .maybeSingle();
    if (profile == null || profile['is_verified_agu'] != true) {
      throw const VerificationRequiredException();
    }
    return uid;
  }

  // ---------------------------------------------------------------------------
  // Realtime
  // ---------------------------------------------------------------------------

  @override
  Stream<void> get changes => _changesController.stream;

  void _subscribeRealtime() {
    void emit(PostgresChangePayload _) {
      if (!_changesController.isClosed) _changesController.add(null);
    }

    _channel = _client
        .channel('campus_voice_feed')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'posts',
          callback: emit,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'comments',
          callback: emit,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'post_votes',
          callback: emit,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'comment_votes',
          callback: emit,
        )
        .subscribe();
  }

  Future<void> _unsubscribeRealtime() async {
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      await _client.removeChannel(channel);
    }
  }

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------

  @override
  Future<List<ForumMessage>> getMessages() async {
    final uid = _uid;

    final posts = List<Map<String, dynamic>>.from(
      await _client
          .from('posts')
          .select(_postColumns)
          .order('created_at', ascending: false),
    );
    final postIds = posts.map((p) => '${p['id']}').toList();

    var comments = <Map<String, dynamic>>[];
    final votesByPost = <String, int>{};
    final likedCommentIds = <String>{};
    final reportedPosts = <String>{};
    final reportedComments = <String>{};

    if (postIds.isNotEmpty) {
      comments = List<Map<String, dynamic>>.from(
        await _client
            .from('comments')
            .select(_commentColumns)
            .inFilter('post_id', postIds)
            .order('created_at', ascending: true),
      );

      if (uid != null) {
        final votes = await _client
            .from('post_votes')
            .select('post_id, vote_type')
            .eq('user_id', uid);
        for (final v in votes) {
          votesByPost['${v['post_id']}'] = (v['vote_type'] as num).toInt();
        }

        if (comments.isNotEmpty) {
          try {
            final commentVotes = await _client
                .from('comment_votes')
                .select('comment_id')
                .eq('user_id', uid);
            for (final cv in commentVotes) {
              likedCommentIds.add('${cv['comment_id']}');
            }
          } catch (_) {
            // Gracefully handle if comment_votes table hasn't been migrated yet.
          }
        }

        try {
          final reports = await _client
              .from('reports')
              .select('target_type, target_id')
              .eq('reporter_id', uid);
          for (final r in reports) {
            if (r['target_type'] == 'post') {
              reportedPosts.add('${r['target_id']}');
            } else {
              reportedComments.add('${r['target_id']}');
            }
          }
        } catch (_) {
          // Reports may not be readable under RLS; treat as "not reported".
        }
      }
    }

    final authorIds = <String>{
      for (final p in posts)
        if (p['author_id'] != null) '${p['author_id']}',
      for (final c in comments)
        if (c['author_id'] != null) '${c['author_id']}',
    }.toList();

    final profilesById = <String, Map<String, dynamic>>{};
    if (authorIds.isNotEmpty) {
      final profiles = await _client
          .from('profiles')
          .select('id, nickname, avatar_color, is_verified_agu')
          .inFilter('id', authorIds);
      for (final p in profiles) {
        profilesById['${p['id']}'] = p;
      }
    }

    final commentsByPost = <String, List<Map<String, dynamic>>>{};
    for (final c in comments) {
      commentsByPost.putIfAbsent('${c['post_id']}', () => []).add(c);
    }

    final result = posts.map((row) {
      final id = '${row['id']}';
      final authorId = '${row['author_id']}';
      final profile = profilesById[authorId];
      final attachmentUrl = row['attachment_url'] as String?;
      final attachment = (attachmentUrl != null && attachmentUrl.isNotEmpty)
          ? ForumAttachment(
              url: attachmentUrl,
              name: (row['attachment_name'] as String?) ?? 'attachment',
              type: (row['attachment_type'] as String?) ??
                  AttachmentTypes.document,
            )
          : null;
      return ForumMessage(
        id: id,
        authorId: authorId,
        author: (profile?['nickname'] as String?) ?? 'u/anonim',
        authorIsVerified: profile?['is_verified_agu'] == true,
        authorAvatar: (profile?['avatar_color'] as String?) ?? '',
        community: '',
        category: (row['category'] as String?) ?? ForumCategories.general,
        status: (row['status'] as String?) ?? PostStatuses.open,
        statusNote: row['status_note'] as String?,
        title: (row['title'] as String?) ?? '',
        content: (row['content'] as String?) ?? '',
        createdAt: _parseDate(row['created_at']),
        score: (row['score'] as num?)?.toInt() ?? 0,
        userVote: votesByPost[id] ?? 0,
        isReported: reportedPosts.contains(id),
        attachment: attachment,
        comments: _buildCommentTree(
          commentsByPost[id] ?? const [],
          profilesById,
          likedCommentIds,
          reportedComments,
        ),
      );
    }).toList();

    _cache = result;
    return List<ForumMessage>.unmodifiable(result);
  }

  List<ForumComment> _buildCommentTree(
    List<Map<String, dynamic>> rows,
    Map<String, Map<String, dynamic>> profilesById,
    Set<String> likedCommentIds,
    Set<String> reportedComments,
  ) {
    final childrenByParent = <String?, List<Map<String, dynamic>>>{};
    for (final row in rows) {
      final parent = row['parent_comment_id'];
      childrenByParent
          .putIfAbsent(parent == null ? null : '$parent', () => [])
          .add(row);
    }

    ForumComment build(Map<String, dynamic> row) {
      final id = '${row['id']}';
      final authorId = '${row['author_id']}';
      final liked = likedCommentIds.contains(id);
      final parent = row['parent_comment_id'];
      return ForumComment(
        id: id,
        authorId: authorId,
        author:
            (profilesById[authorId]?['nickname'] as String?) ?? 'u/anonim',
        authorAvatar:
            (profilesById[authorId]?['avatar_color'] as String?) ?? '',
        authorIsVerified: profilesById[authorId]?['is_verified_agu'] == true,
        text: (row['content'] as String?) ?? '',
        createdAt: _parseDate(row['created_at']),
        parentId: parent == null ? null : '$parent',
        likes: (row['likes'] as num?)?.toInt() ?? 0,
        isLiked: liked,
        isReported: reportedComments.contains(id),
        replies: (childrenByParent[id] ?? const []).map(build).toList(),
      );
    }

    return (childrenByParent[null] ?? const []).map(build).toList();
  }

  DateTime _parseDate(dynamic value) {
    if (value is String) {
      return DateTime.tryParse(value)?.toLocal() ?? DateTime.now();
    }
    return DateTime.now();
  }

  Future<ForumMessage> _cachedOrFetch(String messageId) async {
    for (final m in _cache) {
      if (m.id == messageId) return m;
    }
    final fresh = await getMessages();
    return fresh.firstWhere(
      (m) => m.id == messageId,
      orElse: () => throw StateError('Message $messageId not found'),
    );
  }

  Future<ForumMessage> _refetch(String messageId) async {
    final fresh = await getMessages();
    return fresh.firstWhere(
      (m) => m.id == messageId,
      orElse: () => throw StateError('Message $messageId not found'),
    );
  }

  void _replaceCached(ForumMessage updated) {
    _cache = _cache.map((m) => m.id == updated.id ? updated : m).toList();
  }

  // ---------------------------------------------------------------------------
  // Posts
  // ---------------------------------------------------------------------------

  String? _extractStoragePath(String? publicUrl) {
    if (publicUrl == null || publicUrl.isEmpty) return null;
    const marker = '/storage/v1/object/public/$_attachmentsBucket/';
    final idx = publicUrl.indexOf(marker);
    if (idx == -1) return null;
    return Uri.decodeComponent(publicUrl.substring(idx + marker.length));
  }

  Future<void> _removeStorageFileByUrl(String? publicUrl) async {
    final path = _extractStoragePath(publicUrl);
    if (path == null || path.isEmpty) return;
    try {
      await _client.storage.from(_attachmentsBucket).remove([path]);
    } catch (_) {
      // Never block deletion/rollback if the storage object was already removed.
    }
  }

  Future<({ForumAttachment attachment, String objectPath})> _uploadAttachment(
    String uid,
    PendingAttachment attachment,
  ) async {
    final safeName =
        attachment.name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final objectPath =
        '$uid/${DateTime.now().millisecondsSinceEpoch}_$safeName';

    await _client.storage.from(_attachmentsBucket).uploadBinary(
          objectPath,
          attachment.bytes,
          fileOptions: FileOptions(
            contentType: attachment.mimeType,
            upsert: false,
          ),
        );

    final publicUrl =
        _client.storage.from(_attachmentsBucket).getPublicUrl(objectPath);

    return (
      attachment: ForumAttachment(
        url: publicUrl,
        name: attachment.name,
        type: attachment.type,
      ),
      objectPath: objectPath,
    );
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
    final uid = await _requireVerifiedUid();
    ForumAttachment? uploaded;
    String? uploadedPath;
    if (attachment != null) {
      final result = await _uploadAttachment(uid, attachment);
      uploaded = result.attachment;
      uploadedPath = result.objectPath;
    }

    final Map<String, dynamic> row;
    try {
      row = await _client
          .from('posts')
          .insert({
            'author_id': uid,
            'category': category,
            'title': title,
            'content': content,
            'status': PostStatuses.open,
            if (uploaded != null) ...{
              'attachment_url': uploaded.url,
              'attachment_name': uploaded.name,
              'attachment_type': uploaded.type,
            },
          })
          .select(_postColumns)
          .single();
    } catch (_) {
      if (uploadedPath != null) {
        try {
          await _client.storage.from(_attachmentsBucket).remove([uploadedPath]);
        } catch (_) {}
      }
      rethrow;
    }

    final message = ForumMessage(
      id: '${row['id']}',
      authorId: uid,
      author: author,
      authorIsVerified: authorIsVerified,
      authorAvatar: '',
      community: '',
      category: (row['category'] as String?) ?? category,
      status: (row['status'] as String?) ?? PostStatuses.open,
      title: (row['title'] as String?) ?? title,
      content: (row['content'] as String?) ?? content,
      createdAt: _parseDate(row['created_at']),
      score: (row['score'] as num?)?.toInt() ?? 0,
      attachment: uploaded,
    );
    _cache = [message, ..._cache];
    return message;
  }

  @override
  Future<ForumMessage> voteMessage({
    required String messageId,
    required int vote,
  }) async {
    final uid = await _requireVerifiedUid();
    final current = await _cachedOrFetch(messageId);
    final nextVote = current.userVote == vote ? 0 : vote;

    if (nextVote == 0) {
      await _client
          .from('post_votes')
          .delete()
          .eq('user_id', uid)
          .eq('post_id', messageId);
    } else {
      await _client.from('post_votes').upsert(
        {'user_id': uid, 'post_id': messageId, 'vote_type': nextVote},
        onConflict: 'user_id,post_id',
      );
    }

    // posts.score is recomputed by a DB trigger; mirror it locally so the UI
    // stays consistent until the Realtime refresh arrives.
    final updated = current.copyWith(
      userVote: nextVote,
      score: current.score + (nextVote - current.userVote),
    );
    _replaceCached(updated);
    return updated;
  }

  @override
  Future<ForumMessage> updateMessageStatus({
    required String messageId,
    required String status,
    String? statusNote,
  }) async {
    final trimmedNote = statusNote?.trim();
    final noteValue =
        (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote;
    await _client
        .from('posts')
        .update({'status': status, 'status_note': noteValue}).eq('id', messageId);
    final updated = (await _cachedOrFetch(messageId)).copyWith(
      status: status,
      statusNote: noteValue,
      clearStatusNote: noteValue == null,
    );
    _replaceCached(updated);
    return updated;
  }

  @override
  Future<ForumMessage> reportMessage(
    String messageId, {
    String reason = 'inappropriate',
  }) async {
    final uid = await _requireVerifiedUid();
    final cleanReason =
        reason.trim().isEmpty ? 'inappropriate' : reason.trim();
    await _client.from('reports').insert({
      'target_type': 'post',
      'target_id': messageId,
      'reporter_id': uid,
      'reason': cleanReason,
    });
    final updated =
        (await _cachedOrFetch(messageId)).copyWith(isReported: true);
    _replaceCached(updated);
    return updated;
  }

  @override
  Future<void> deleteMessage(String messageId) async {
    String? attachmentUrl;
    for (final m in _cache) {
      if (m.id == messageId) {
        attachmentUrl = m.attachment?.url;
        break;
      }
    }

    // comments and post_votes rows are removed via ON DELETE CASCADE.
    await _client.from('posts').delete().eq('id', messageId);
    _cache = _cache.where((m) => m.id != messageId).toList();

    await _removeStorageFileByUrl(attachmentUrl);
  }

  // ---------------------------------------------------------------------------
  // Comments
  // ---------------------------------------------------------------------------

  @override
  Future<ForumMessage> addComment({
    required String messageId,
    required String author,
    String authorId = '',
    bool authorIsVerified = false,
    required String text,
    String? parentCommentId,
  }) async {
    final uid = await _requireVerifiedUid();
    await _client.from('comments').insert({
      'post_id': messageId,
      'parent_comment_id': parentCommentId,
      'author_id': uid,
      'content': text,
    });
    return _refetch(messageId);
  }

  @override
  Future<ForumMessage> toggleCommentLike({
    required String messageId,
    required String commentId,
  }) async {
    final uid = await _requireVerifiedUid();
    final current = await _cachedOrFetch(messageId);
    final target = _findComment(current.comments, commentId);
    final nextLiked = !(target?.isLiked ?? false);

    if (nextLiked) {
      await _client.from('comment_votes').upsert(
        {'user_id': uid, 'comment_id': commentId},
        onConflict: 'user_id,comment_id',
      );
    } else {
      await _client
          .from('comment_votes')
          .delete()
          .eq('user_id', uid)
          .eq('comment_id', commentId);
    }

    // comments.likes is recomputed by a DB trigger; mirror locally until Realtime arrives.
    final updated = current.copyWith(
      comments: _mapComment(current.comments, commentId, (c) {
        return c.copyWith(
          isLiked: nextLiked,
          likes: (c.likes + (nextLiked ? 1 : -1)).clamp(0, 1 << 30),
        );
      }),
    );
    _replaceCached(updated);
    return updated;
  }

  @override
  Future<ForumMessage> reportComment({
    required String messageId,
    required String commentId,
    String reason = 'inappropriate',
  }) async {
    final uid = await _requireVerifiedUid();
    final cleanReason =
        reason.trim().isEmpty ? 'inappropriate' : reason.trim();
    await _client.from('reports').insert({
      'target_type': 'comment',
      'target_id': commentId,
      'reporter_id': uid,
      'reason': cleanReason,
    });
    final current = await _cachedOrFetch(messageId);
    final updated = current.copyWith(
      comments: _mapComment(
        current.comments,
        commentId,
        (c) => c.copyWith(isReported: true),
      ),
    );
    _replaceCached(updated);
    return updated;
  }

  // ---------------------------------------------------------------------------
  // Admin Moderation
  // ---------------------------------------------------------------------------

  @override
  Future<List<ForumReport>> getReports() async {
    final rows = List<Map<String, dynamic>>.from(
      await _client
          .from('reports')
          .select('id, target_type, target_id, reporter_id, reason, created_at')
          .order('created_at', ascending: false),
    );
    if (rows.isEmpty) return const [];

    final postIds = <String>{};
    final commentIds = <String>{};
    final profileIds = <String>{};

    for (final r in rows) {
      if (r['reporter_id'] != null) profileIds.add('${r['reporter_id']}');
      final targetId = '${r['target_id']}';
      if (r['target_type'] == 'post') {
        postIds.add(targetId);
      } else {
        commentIds.add(targetId);
      }
    }

    final postsById = <String, Map<String, dynamic>>{};
    if (postIds.isNotEmpty) {
      final postRows = await _client
          .from('posts')
          .select('id, title, content, author_id')
          .inFilter('id', postIds.toList());
      for (final p in postRows) {
        postsById['${p['id']}'] = p;
        if (p['author_id'] != null) profileIds.add('${p['author_id']}');
      }
    }

    final commentsById = <String, Map<String, dynamic>>{};
    if (commentIds.isNotEmpty) {
      final commentRows = await _client
          .from('comments')
          .select('id, post_id, content, author_id')
          .inFilter('id', commentIds.toList());
      for (final c in commentRows) {
        commentsById['${c['id']}'] = c;
        if (c['author_id'] != null) profileIds.add('${c['author_id']}');
      }
    }

    final profilesById = <String, Map<String, dynamic>>{};
    if (profileIds.isNotEmpty) {
      final profileRows = await _client
          .from('profiles')
          .select('id, nickname')
          .inFilter('id', profileIds.toList());
      for (final p in profileRows) {
        profilesById['${p['id']}'] = p;
      }
    }

    return rows.map((row) {
      final targetType = '${row['target_type']}';
      final targetId = '${row['target_id']}';
      final reporterId = '${row['reporter_id']}';
      final reporterName =
          (profilesById[reporterId]?['nickname'] as String?) ?? 'u/anonim';

      String? postId;
      String? targetAuthorId;
      String targetPreview = '';
      if (targetType == 'post') {
        postId = targetId;
        final post = postsById[targetId];
        targetAuthorId = post?['author_id']?.toString();
        final title = (post?['title'] as String?) ?? '';
        final content = (post?['content'] as String?) ?? '';
        targetPreview = title.isNotEmpty ? title : content;
      } else {
        final comment = commentsById[targetId];
        postId = comment?['post_id']?.toString();
        targetAuthorId = comment?['author_id']?.toString();
        targetPreview = (comment?['content'] as String?) ?? '';
      }

      final targetAuthorName = targetAuthorId != null
          ? (profilesById[targetAuthorId]?['nickname'] as String?)
          : null;

      return ForumReport(
        id: '${row['id']}',
        targetType: targetType,
        targetId: targetId,
        postId: postId,
        reporterId: reporterId,
        reporterName: reporterName,
        targetAuthorId: targetAuthorId,
        targetAuthorName: targetAuthorName,
        targetPreview: targetPreview,
        reason: (row['reason'] as String?) ?? 'inappropriate',
        createdAt: _parseDate(row['created_at']),
      );
    }).toList();
  }

  @override
  Future<void> dismissReport(String reportId) async {
    await _client.from('reports').delete().eq('id', reportId);
  }

  @override
  Future<List<ModerationProfile>> getProfiles() async {
    final rows = List<Map<String, dynamic>>.from(
      await _client
          .from('profiles')
          .select('id, nickname, role, is_verified_agu, is_banned, avatar_color')
          .order('created_at', ascending: false),
    );
    return rows.map((row) {
      return ModerationProfile(
        id: '${row['id']}',
        nickname: (row['nickname'] as String?) ?? 'u/anonim',
        role: (row['role'] as String?) ?? 'student',
        isVerifiedAgu: row['is_verified_agu'] == true,
        isBanned: row['is_banned'] == true,
        avatarColor: (row['avatar_color'] as String?) ?? '',
      );
    }).toList();
  }

  @override
  Future<void> setUserBanned({
    required String userId,
    required bool banned,
  }) async {
    await _client
        .from('profiles')
        .update({'is_banned': banned}).eq('id', userId);
  }

  @override
  Future<ForumMessage> deleteComment({
    required String messageId,
    required String commentId,
  }) async {
    // Child replies are removed automatically via ON DELETE CASCADE so a regular
    // user deleting their own comment doesn't trip RLS on other users' replies.
    await _client.from('comments').delete().eq('id', commentId);
    return _refetch(messageId);
  }

  ForumComment? _findComment(List<ForumComment> comments, String id) {
    for (final c in comments) {
      if (c.id == id) return c;
      final nested = _findComment(c.replies, id);
      if (nested != null) return nested;
    }
    return null;
  }

  List<ForumComment> _mapComment(
    List<ForumComment> comments,
    String commentId,
    ForumComment Function(ForumComment) transform,
  ) {
    return comments.map((c) {
      if (c.id == commentId) return transform(c);
      if (c.replies.isEmpty) return c;
      return c.copyWith(replies: _mapComment(c.replies, commentId, transform));
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // Demo data
  // ---------------------------------------------------------------------------

  @override
  Future<List<ForumMessage>> loadSampleAguData() async {
    final uid = _requireUid();
    for (final sample in aguSampleSeedMessages()) {
      final row = await _client
          .from('posts')
          .insert({
            'author_id': uid,
            'category': sample.category,
            'title': sample.title,
            'content': sample.content,
            'status': sample.status,
          })
          .select('id')
          .single();
      await _insertCommentTree('${row['id']}', sample.comments, null, uid);
    }
    return getMessages();
  }

  Future<void> _insertCommentTree(
    String postId,
    List<ForumComment> comments,
    String? parentId,
    String uid,
  ) async {
    for (final comment in comments) {
      final row = await _client
          .from('comments')
          .insert({
            'post_id': postId,
            'parent_comment_id': parentId,
            'author_id': uid,
            'content': comment.text,
          })
          .select('id')
          .single();
      if (comment.replies.isNotEmpty) {
        await _insertCommentTree(postId, comment.replies, '${row['id']}', uid);
      }
    }
  }

  /// Admin-only (enforced by RLS): deletes every post; comments & votes cascade.
  @override
  Future<void> clearAllData() async {
    final paths = <String>[];
    for (final m in _cache) {
      final path = _extractStoragePath(m.attachment?.url);
      if (path != null) paths.add(path);
    }
    await _client.from('posts').delete().not('id', 'is', null);
    _cache = const [];
    if (paths.isNotEmpty) {
      try {
        await _client.storage.from(_attachmentsBucket).remove(paths);
      } catch (_) {}
    }
  }
}
