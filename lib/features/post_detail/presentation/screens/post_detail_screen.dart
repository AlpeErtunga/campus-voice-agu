import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/attachment_preview.dart';
import '../../../../core/widgets/forum_badges.dart';
import '../../../../core/widgets/responsive_body.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../../../feed/data/forum_repository.dart';
import '../../../feed/domain/models/forum_message.dart';
import '../../../feed/presentation/providers/feed_provider.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../widgets/comment_tree_tile.dart';
import '../widgets/reply_input_bar.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  final String messageId;

  const PostDetailScreen({
    super.key,
    required this.messageId,
  });

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();
  final Set<String> _collapsedCommentIds = {};
  ForumComment? _replyingToComment;

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  void _toggleCollapse(String commentId) {
    setState(() {
      if (_collapsedCommentIds.contains(commentId)) {
        _collapsedCommentIds.remove(commentId);
      } else {
        _collapsedCommentIds.add(commentId);
      }
    });
  }

  void _showVerifyRequiredSnackBar() {
    final strings = ref.read(stringsProvider);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(strings.verifyToVoteOrReport),
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: strings.signInTab,
            onPressed: () {
              ScaffoldMessenger.of(context).clearSnackBars();
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
          ),
        ),
      );
  }

  void _startReply(ForumComment comment) {
    if (!ref.read(currentUserProvider).isVerifiedAgu) {
      _showVerifyRequiredSnackBar();
      return;
    }
    setState(() {
      _replyingToComment = comment;
    });
    _commentFocusNode.requestFocus();
  }

  Future<void> _runAction(
    Future<void> Function() action, {
    String? successMessage,
  }) async {
    final strings = ref.read(stringsProvider);
    try {
      await action();
      if (successMessage != null && mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(successMessage),
              duration: const Duration(seconds: 2),
            ),
          );
      }
    } on VerificationRequiredException {
      if (mounted) _showVerifyRequiredSnackBar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(strings.operationFailed('$e'))),
          );
      }
    }
  }

  Future<void> _deleteComment(ForumComment comment) async {
    final strings = ref.read(stringsProvider);
    final confirmed = await showDeleteConfirmDialog(
      context: context,
      title: strings.confirmDeleteTitle,
      message: strings.confirmDeleteCommentBody,
      strings: strings,
    );
    if (!confirmed || !mounted) return;

    final notifier = ref.read(feedProvider.notifier);
    final undoDuration = ref.read(undoDeleteDurationProvider);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      if (_replyingToComment?.id == comment.id) {
        _replyingToComment = null;
      }
    });

    notifier.scheduleDeleteComment(
      messageId: widget.messageId,
      commentId: comment.id,
      onError: (e) {
        messenger
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(strings.operationFailed('$e'))));
      },
    );

    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(strings.commentDeletedUndo),
          duration: undoDuration,
          action: SnackBarAction(
            label: strings.undo,
            onPressed: () {
              notifier.undoDeleteComment(comment.id);
              messenger
                ..clearSnackBars()
                ..showSnackBar(
                  SnackBar(
                    content: Text(strings.restoredMessage),
                    duration: const Duration(seconds: 2),
                  ),
                );
            },
          ),
        ),
      );
  }

  Future<void> _submitComment() async {
    final currentUser = ref.read(currentUserProvider);
    if (!currentUser.isVerifiedAgu) {
      _showVerifyRequiredSnackBar();
      return;
    }
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final strings = ref.read(stringsProvider);
    final parentId = _replyingToComment?.id;

    try {
      await ref.read(feedProvider.notifier).addComment(
            messageId: widget.messageId,
            author: currentUser.username,
            authorId: currentUser.id,
            authorIsVerified: currentUser.isVerifiedAgu,
            text: text,
            parentCommentId: parentId,
          );

      _commentController.clear();
      setState(() {
        if (parentId != null) {
          _collapsedCommentIds.remove(parentId);
        }
        _replyingToComment = null;
      });
      _commentFocusNode.unfocus();
    } on CooldownActiveException {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(strings.cooldownWarning),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(content: Text(strings.operationFailed('$e'))),
          );
      }
    }
  }

  Future<void> _deletePost() async {
    final strings = ref.read(stringsProvider);
    final confirmed = await showDeleteConfirmDialog(
      context: context,
      title: strings.confirmDeleteTitle,
      message: strings.confirmDeletePostBody,
      strings: strings,
    );
    if (!confirmed || !mounted) return;

    final notifier = ref.read(feedProvider.notifier);
    final undoDuration = ref.read(undoDeleteDurationProvider);
    final messenger = ScaffoldMessenger.of(context);
    final postId = widget.messageId;

    notifier.scheduleDeleteMessage(
      postId,
      onError: (e) {
        messenger
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(strings.operationFailed('$e'))));
      },
    );

    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(strings.postDeletedUndo),
          duration: undoDuration,
          action: SnackBarAction(
            label: strings.undo,
            onPressed: () {
              notifier.undoDeleteMessage(postId);
              messenger
                ..clearSnackBars()
                ..showSnackBar(
                  SnackBar(
                    content: Text(strings.restoredMessage),
                    duration: const Duration(seconds: 2),
                  ),
                );
            },
          ),
        ),
      );

    Navigator.of(context).pop();
  }

  Future<void> _sharePost(ForumMessage message) async {
    final strings = ref.read(stringsProvider);
    final shareText =
        '${message.title}\nhttps://alpeertunga.github.io/campus-voice-agu/#/post/${message.id}';
    await Clipboard.setData(ClipboardData(text: shareText));
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(strings.shareCopiedMessage),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  Future<void> _toggleBookmark(String postId, bool wasBookmarked) async {
    final strings = ref.read(stringsProvider);
    await ref.read(bookmarksProvider.notifier).toggle(postId);
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              wasBookmarked
                  ? strings.removedSavedPostMessage
                  : strings.savedPostMessage,
            ),
            duration: const Duration(seconds: 2),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final message = ref.watch(postByIdProvider(widget.messageId));
    final strings = ref.watch(stringsProvider);
    final currentUser = ref.watch(currentUserProvider);
    final bookmarks = ref.watch(bookmarksProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (message == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.postTitle)),
        body: Center(child: Text(strings.postNotFound)),
      );
    }

    final isAuthor = currentUser.owns(
      authorId: message.authorId,
      authorName: message.author,
    );
    final canDeletePost = currentUser.isAdmin || isAuthor;
    final isBookmarked = bookmarks.contains(message.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          strings.postTitle,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              if (value == 'delete' && canDeletePost) {
                await _deletePost();
              } else if (value == 'status' && currentUser.isAdmin) {
                final result = await showStatusPickerDialog(
                  context: context,
                  currentStatus: message.status,
                  currentNote: message.statusNote,
                  strings: strings,
                );
                if (result != null) {
                  await _runAction(
                    () => ref.read(feedProvider.notifier).updateMessageStatus(
                          messageId: message.id,
                          status: result.status,
                          statusNote: result.note,
                        ),
                  );
                }
              } else if (value == 'report' && !message.isReported) {
                if (!currentUser.isVerifiedAgu) {
                  _showVerifyRequiredSnackBar();
                  return;
                }
                final reason =
                    await showReportDialog(context: context, strings: strings);
                if (reason == null || !mounted) return;
                await _runAction(
                  () => ref
                      .read(feedProvider.notifier)
                      .reportMessage(message.id, reason: reason),
                  successMessage: strings.reportSubmitted,
                );
              }
            },
            itemBuilder: (context) {
              final items = <PopupMenuEntry<String>>[];
              if (currentUser.isAdmin) {
                items.add(
                  PopupMenuItem<String>(
                    value: 'status',
                    child: Row(
                      children: [
                        Icon(
                          Icons.sync_alt_rounded,
                          color: Theme.of(context).colorScheme.primary,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(strings.changeStatus),
                      ],
                    ),
                  ),
                );
              }
              if (canDeletePost) {
                items.add(
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.red,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          strings.delete,
                          style: const TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              if (!isAuthor) {
                items.add(
                  PopupMenuItem<String>(
                    value: 'report',
                    enabled: !message.isReported,
                    child: Row(
                      children: [
                        Icon(
                          Icons.flag_outlined,
                          color: message.isReported
                              ? Colors.grey
                              : Colors.amber.shade800,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          message.isReported
                              ? strings.reportedBadge
                              : strings.reportContent,
                        ),
                      ],
                    ),
                  ),
                );
              }
              return items;
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ResponsiveBody(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  _PostHeaderSection(
                    message: message,
                    isDark: isDark,
                    isBookmarked: isBookmarked,
                    categoryLabel: strings.categoryLabel(message.category),
                    statusLabel: strings.statusLabel(message.status),
                    officialNoteTitle: strings.officialNoteTitle,
                    reportedLabel: strings.reportedBadge,
                    verifiedShort: strings.verifiedAguShort,
                    verifiedTooltip: strings.verifiedAguBadge,
                    openDocumentLabel: strings.openDocument,
                    upvoteTooltip: strings.upvoteTooltip,
                    downvoteTooltip: strings.downvoteTooltip,
                    bookmarkTooltip: isBookmarked
                        ? strings.removeBookmarkTooltip
                        : strings.bookmarkTooltip,
                    shareTooltip: strings.shareTooltip,
                    onUpvote: () {
                      if (!currentUser.isVerifiedAgu) {
                        _showVerifyRequiredSnackBar();
                        return;
                      }
                      _runAction(
                        () => ref
                            .read(feedProvider.notifier)
                            .voteMessage(messageId: message.id, vote: 1),
                      );
                    },
                    onDownvote: () {
                      if (!currentUser.isVerifiedAgu) {
                        _showVerifyRequiredSnackBar();
                        return;
                      }
                      _runAction(
                        () => ref
                            .read(feedProvider.notifier)
                            .voteMessage(messageId: message.id, vote: -1),
                      );
                    },
                    onBookmarkTap: () =>
                        _toggleBookmark(message.id, isBookmarked),
                    onShareTap: () => _sharePost(message),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    child: Row(
                      children: [
                        const Icon(Icons.forum_outlined, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          strings.commentsCount(message.totalCommentCount),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (message.comments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Column(
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 48,
                            color: Colors.grey.withAlpha(120),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            strings.noCommentsYet,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            strings.beFirstToComment,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...message.comments.map(
                      (comment) => CommentTreeTile(
                        key: ValueKey(comment.id),
                        comment: comment,
                        collapsedIds: _collapsedCommentIds,
                        onToggleCollapse: _toggleCollapse,
                        onReplyTap: _startReply,
                        onLikeTap: (c) {
                          if (!currentUser.isVerifiedAgu) {
                            _showVerifyRequiredSnackBar();
                            return;
                          }
                          _runAction(
                            () => ref
                                .read(feedProvider.notifier)
                                .toggleCommentLike(
                                  messageId: message.id,
                                  commentId: c.id,
                                ),
                          );
                        },
                        onDeleteTap: _deleteComment,
                        onReportTap: (c) async {
                          if (!currentUser.isVerifiedAgu) {
                            _showVerifyRequiredSnackBar();
                            return;
                          }
                          final reason = await showReportDialog(
                            context: context,
                            strings: strings,
                          );
                          if (reason == null || !mounted) return;
                          await _runAction(
                            () => ref.read(feedProvider.notifier).reportComment(
                                  messageId: message.id,
                                  commentId: c.id,
                                  reason: reason,
                                ),
                            successMessage: strings.reportSubmitted,
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          ReplyInputBar(
            controller: _commentController,
            focusNode: _commentFocusNode,
            replyingTo: _replyingToComment,
            isReadOnly: !currentUser.isVerifiedAgu,
            onReadOnlyTap: _showVerifyRequiredSnackBar,
            onCancelReply: () {
              setState(() {
                _replyingToComment = null;
              });
            },
            onSubmit: _submitComment,
          ),
        ],
      ),
    );
  }
}

class _PostHeaderSection extends StatelessWidget {
  final ForumMessage message;
  final bool isDark;
  final bool isBookmarked;
  final String categoryLabel;
  final String statusLabel;
  final String officialNoteTitle;
  final String reportedLabel;
  final String verifiedShort;
  final String verifiedTooltip;
  final String openDocumentLabel;
  final String upvoteTooltip;
  final String downvoteTooltip;
  final String bookmarkTooltip;
  final String shareTooltip;
  final VoidCallback onUpvote;
  final VoidCallback onDownvote;
  final VoidCallback onBookmarkTap;
  final VoidCallback onShareTap;

  const _PostHeaderSection({
    required this.message,
    required this.isDark,
    required this.isBookmarked,
    required this.categoryLabel,
    required this.statusLabel,
    required this.officialNoteTitle,
    required this.reportedLabel,
    required this.verifiedShort,
    required this.verifiedTooltip,
    required this.openDocumentLabel,
    required this.upvoteTooltip,
    required this.downvoteTooltip,
    required this.bookmarkTooltip,
    required this.shareTooltip,
    required this.onUpvote,
    required this.onDownvote,
    required this.onBookmarkTap,
    required this.onShareTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final avatarColor =
        parseHexColor(message.authorAvatar) ?? theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: avatarColor.withAlpha(40),
                child: Text(
                  message.author.isNotEmpty
                      ? message.author[0].toUpperCase()
                      : '?',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: avatarColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        message.author,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    if (message.authorIsVerified) ...[
                      const SizedBox(width: 5),
                      VerifiedAguBadge(
                        label: verifiedShort,
                        tooltip: verifiedTooltip,
                      ),
                    ],
                    const SizedBox(width: 6),
                    Text(
                      '• ${message.timeAgo}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? Colors.grey.shade400
                            : Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              StatusBadge(status: message.status, label: statusLabel),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withAlpha(24),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  categoryLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              if (message.isReported)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.amber.withAlpha(35),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    reportedLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.amber.shade800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message.title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 19,
              height: 1.25,
            ),
          ),
          if (message.content.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              message.content,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark ? Colors.grey.shade300 : Colors.grey.shade800,
                fontSize: 15,
                height: 1.45,
              ),
            ),
          ],
          if (message.attachment != null) ...[
            const SizedBox(height: 12),
            AttachmentPreview(
              attachment: message.attachment!,
              maxImageHeight: 360,
              openDocumentLabel: openDocumentLabel,
            ),
          ],
          if (message.statusNote != null &&
              message.statusNote!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            StatusNoteBanner(
              status: message.status,
              title: officialNoteTitle,
              note: message.statusNote!,
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: message.userVote != 0
                      ? theme.colorScheme.primary.withAlpha(24)
                      : (isDark ? Colors.grey.shade900 : Colors.grey.shade100),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: upvoteTooltip,
                      constraints:
                          const BoxConstraints(minWidth: 34, minHeight: 32),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      icon: Icon(
                        message.userVote == 1
                            ? Icons.arrow_upward_rounded
                            : Icons.arrow_upward_outlined,
                        size: 17,
                        color: message.userVote == 1
                            ? theme.colorScheme.primary
                            : (isDark
                                ? Colors.grey.shade400
                                : Colors.grey.shade700),
                      ),
                      onPressed: onUpvote,
                    ),
                    Text(
                      '${message.score}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: message.userVote == 1
                            ? theme.colorScheme.primary
                            : (message.userVote == -1
                                ? Colors.indigo
                                : (isDark
                                    ? Colors.grey.shade300
                                    : Colors.grey.shade800)),
                      ),
                    ),
                    IconButton(
                      tooltip: downvoteTooltip,
                      constraints:
                          const BoxConstraints(minWidth: 34, minHeight: 32),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      icon: Icon(
                        message.userVote == -1
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_downward_outlined,
                        size: 17,
                        color: message.userVote == -1
                            ? Colors.indigo
                            : (isDark
                                ? Colors.grey.shade400
                                : Colors.grey.shade700),
                      ),
                      onPressed: onDownvote,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: bookmarkTooltip,
                icon: Icon(
                  isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  size: 20,
                  color: isBookmarked
                      ? theme.colorScheme.primary
                      : (isDark ? Colors.grey.shade400 : Colors.grey.shade700),
                ),
                onPressed: onBookmarkTap,
              ),
              IconButton(
                tooltip: shareTooltip,
                icon: Icon(
                  Icons.share_outlined,
                  size: 19,
                  color: isDark ? Colors.grey.shade400 : Colors.grey.shade700,
                ),
                onPressed: onShareTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
