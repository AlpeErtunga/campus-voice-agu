import 'dart:typed_data';
import '../../../../core/utils/time_formatter.dart';

class AttachmentTypes {
  static const String image = 'image';
  static const String document = 'document';
}

/// An unsent file picked from the device, ready to be uploaded or stored.
class PendingAttachment {
  final Uint8List bytes;
  final String name;
  final String type; // 'image' or 'document'
  final String mimeType;

  const PendingAttachment({
    required this.bytes,
    required this.name,
    required this.type,
    required this.mimeType,
  });

  bool get isImage => type == AttachmentTypes.image;
  int get sizeBytes => bytes.length;
}

/// A persisted photo or document attached to a post.
class ForumAttachment {
  final String url;
  final String name;
  final String type; // 'image' or 'document'

  const ForumAttachment({
    required this.url,
    required this.name,
    required this.type,
  });

  bool get isImage => type == AttachmentTypes.image;

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'name': name,
      'type': type,
    };
  }

  factory ForumAttachment.fromJson(Map<String, dynamic> json) {
    return ForumAttachment(
      url: json['url'] as String,
      name: json['name'] as String? ?? 'attachment',
      type: json['type'] as String? ?? AttachmentTypes.document,
    );
  }
}

class ForumCategories {
  static const String all = 'Tümü';
  static const String general = 'Genel';
  static const List<String> postCategories = [
    'Yemekhane',
    'Ulaşım/Ring',
    'Kütüphane',
    'Yurtlar',
    'Akademik',
    'Sosyal/Kulüpler',
    general,
  ];

  static const List<String> filterCategories = [
    all,
    'Yemekhane',
    'Ulaşım/Ring',
    'Kütüphane',
    'Yurtlar',
    'Akademik',
    'Sosyal/Kulüpler',
  ];
}

class PostStatuses {
  static const String open = 'Açık';
  static const String inReview = 'İnceleniyor';
  static const String resolved = 'Çözüldü';

  static const List<String> all = [open, inReview, resolved];
}

class ForumComment {
  final String id;
  final String authorId;
  final String author;
  final String authorAvatar;
  final bool authorIsVerified;
  final String text;
  final DateTime createdAt;
  final String? parentId;
  final int likes;
  final bool isLiked;
  final bool isReported;
  final List<ForumComment> replies;

  const ForumComment({
    required this.id,
    this.authorId = '',
    required this.author,
    this.authorAvatar = '',
    this.authorIsVerified = false,
    required this.text,
    required this.createdAt,
    this.parentId,
    this.likes = 0,
    this.isLiked = false,
    this.isReported = false,
    this.replies = const [],
  });

  String get timeAgo => formatTimeAgo(createdAt);

  int get subtreeCount {
    int count = 1;
    for (final reply in replies) {
      count += reply.subtreeCount;
    }
    return count;
  }

  int get replyCount => subtreeCount - 1;

  ForumComment copyWith({
    String? id,
    String? authorId,
    String? author,
    String? authorAvatar,
    bool? authorIsVerified,
    String? text,
    DateTime? createdAt,
    String? parentId,
    int? likes,
    bool? isLiked,
    bool? isReported,
    List<ForumComment>? replies,
  }) {
    return ForumComment(
      id: id ?? this.id,
      authorId: authorId ?? this.authorId,
      author: author ?? this.author,
      authorAvatar: authorAvatar ?? this.authorAvatar,
      authorIsVerified: authorIsVerified ?? this.authorIsVerified,
      text: text ?? this.text,
      createdAt: createdAt ?? this.createdAt,
      parentId: parentId ?? this.parentId,
      likes: likes ?? this.likes,
      isLiked: isLiked ?? this.isLiked,
      isReported: isReported ?? this.isReported,
      replies: replies ?? this.replies,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'authorId': authorId,
      'author': author,
      'authorAvatar': authorAvatar,
      'authorIsVerified': authorIsVerified,
      'text': text,
      'createdAt': createdAt.toIso8601String(),
      'parentId': parentId,
      'likes': likes,
      'isLiked': isLiked,
      'isReported': isReported,
      'replies': replies.map((r) => r.toJson()).toList(),
    };
  }

  factory ForumComment.fromJson(Map<String, dynamic> json) {
    final rawReplies = json['replies'] as List<dynamic>? ?? const [];
    return ForumComment(
      id: json['id'] as String,
      authorId: json['authorId'] as String? ?? '',
      author: json['author'] as String,
      authorAvatar: json['authorAvatar'] as String? ?? '',
      authorIsVerified: json['authorIsVerified'] as bool? ?? false,
      text: json['text'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      parentId: json['parentId'] as String?,
      likes: json['likes'] as int? ?? 0,
      isLiked: json['isLiked'] as bool? ?? false,
      isReported: json['isReported'] as bool? ?? false,
      replies: rawReplies
          .map((e) => ForumComment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ForumReport {
  final String id;
  final String targetType; // 'post' or 'comment'
  final String targetId;
  final String? postId;
  final String reporterId;
  final String reporterName;
  final String? targetAuthorId;
  final String? targetAuthorName;
  final String targetPreview;
  final String reason;
  final DateTime createdAt;

  const ForumReport({
    required this.id,
    required this.targetType,
    required this.targetId,
    this.postId,
    required this.reporterId,
    required this.reporterName,
    this.targetAuthorId,
    this.targetAuthorName,
    required this.targetPreview,
    required this.reason,
    required this.createdAt,
  });

  String get timeAgo => formatTimeAgo(createdAt);
}

class ModerationProfile {
  final String id;
  final String nickname;
  final String role;
  final bool isVerifiedAgu;
  final bool isBanned;
  final String avatarColor;

  const ModerationProfile({
    required this.id,
    required this.nickname,
    required this.role,
    required this.isVerifiedAgu,
    required this.isBanned,
    this.avatarColor = '',
  });
}

class ForumMessage {
  final String id;
  final String authorId;
  final String author;
  final bool authorIsVerified;
  final String authorAvatar; // hex avatar color from profiles.avatar_color
  final String community;
  final String category;
  final String status;
  final String? statusNote;
  final String title;
  final String content;
  final DateTime createdAt;
  final int score;
  final int userVote; // -1, 0, or 1
  final bool isReported;
  final ForumAttachment? attachment;
  final List<ForumComment> comments;

  const ForumMessage({
    required this.id,
    this.authorId = '',
    required this.author,
    this.authorIsVerified = false,
    required this.authorAvatar,
    required this.community,
    this.category = ForumCategories.general,
    this.status = PostStatuses.open,
    this.statusNote,
    required this.title,
    required this.content,
    required this.createdAt,
    this.score = 0,
    this.userVote = 0,
    this.isReported = false,
    this.attachment,
    this.comments = const [],
  });

  String get timeAgo => formatTimeAgo(createdAt);

  int get totalCommentCount {
    int count = 0;
    for (final comment in comments) {
      count += comment.subtreeCount;
    }
    return count;
  }

  ForumMessage copyWith({
    String? id,
    String? authorId,
    String? author,
    bool? authorIsVerified,
    String? authorAvatar,
    String? community,
    String? category,
    String? status,
    String? statusNote,
    bool clearStatusNote = false,
    String? title,
    String? content,
    DateTime? createdAt,
    int? score,
    int? userVote,
    bool? isReported,
    ForumAttachment? attachment,
    List<ForumComment>? comments,
  }) {
    return ForumMessage(
      id: id ?? this.id,
      authorId: authorId ?? this.authorId,
      author: author ?? this.author,
      authorIsVerified: authorIsVerified ?? this.authorIsVerified,
      authorAvatar: authorAvatar ?? this.authorAvatar,
      community: community ?? this.community,
      category: category ?? this.category,
      status: status ?? this.status,
      statusNote: clearStatusNote ? null : (statusNote ?? this.statusNote),
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      score: score ?? this.score,
      userVote: userVote ?? this.userVote,
      isReported: isReported ?? this.isReported,
      attachment: attachment ?? this.attachment,
      comments: comments ?? this.comments,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'authorId': authorId,
      'author': author,
      'authorIsVerified': authorIsVerified,
      'authorAvatar': authorAvatar,
      'community': community,
      'category': category,
      'status': status,
      'statusNote': statusNote,
      'title': title,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'score': score,
      'userVote': userVote,
      'isReported': isReported,
      'attachment': attachment?.toJson(),
      'comments': comments.map((c) => c.toJson()).toList(),
    };
  }

  factory ForumMessage.fromJson(Map<String, dynamic> json) {
    final rawComments = json['comments'] as List<dynamic>? ?? const [];
    final rawAttachment = json['attachment'] as Map<String, dynamic>?;
    final legacyLikes = json['likes'] as int?;
    final legacyLiked = json['isLiked'] as bool?;
    return ForumMessage(
      id: json['id'] as String,
      authorId: json['authorId'] as String? ?? '',
      author: json['author'] as String,
      authorIsVerified: json['authorIsVerified'] as bool? ?? false,
      authorAvatar: json['authorAvatar'] as String? ?? '',
      community: json['community'] as String? ?? '',
      category: json['category'] as String? ?? ForumCategories.general,
      status: json['status'] as String? ?? PostStatuses.open,
      statusNote: json['statusNote'] as String?,
      title: json['title'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      score: json['score'] as int? ?? legacyLikes ?? 0,
      userVote: json['userVote'] as int? ?? ((legacyLiked ?? false) ? 1 : 0),
      isReported: json['isReported'] as bool? ?? false,
      attachment:
          rawAttachment == null ? null : ForumAttachment.fromJson(rawAttachment),
      comments: rawComments
          .map((e) => ForumComment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
