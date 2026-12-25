import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/attachment_preview.dart';
import '../../../../core/widgets/forum_badges.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../domain/models/forum_message.dart';

class MessageCard extends ConsumerWidget {
  final ForumMessage message;
  final bool isBookmarked;
  final VoidCallback onUpvote;
  final VoidCallback onDownvote;
  final VoidCallback onCommentTap;
  final VoidCallback onBookmarkTap;
  final VoidCallback onShareTap;
  final VoidCallback onDeleteTap;
  final VoidCallback onReportTap;
  final ValueChanged<StatusUpdateResult> onStatusChanged;

  const MessageCard({
    super.key,
    required this.message,
    this.isBookmarked = false,
    required this.onUpvote,
    required this.onDownvote,
    required this.onCommentTap,
    required this.onBookmarkTap,
    required this.onShareTap,
    required this.onDeleteTap,
    required this.onReportTap,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final strings = ref.watch(stringsProvider);
    final currentUser = ref.watch(currentUserProvider);
    final isAuthor = currentUser.owns(
      authorId: message.authorId,
      authorName: message.author,
    );
    final canDelete = currentUser.isAdmin || isAuthor;
    final avatarColor =
        parseHexColor(message.authorAvatar) ?? theme.colorScheme.primary;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 0.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onCommentTap,
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: avatarColor.withAlpha(40),
                    child: Text(
                      message.author.isNotEmpty
                          ? message.author[0].toUpperCase()
                          : '?',
                      style: TextStyle(
                        fontSize: 11,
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
                            label: strings.verifiedAguShort,
                            tooltip: strings.verifiedAguBadge,
                          ),
                        ],
                        const SizedBox(width: 6),
                        Text(
                          '• ${message.timeAgo}',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  StatusBadge(
                    status: message.status,
                    label: strings.statusLabel(message.status),
                  ),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.more_vert,
                      size: 18,
                      color: Colors.grey.shade500,
                    ),
                    onSelected: (value) async {
                      if (value == 'delete' && canDelete) {
                        onDeleteTap();
                      } else if (value == 'status' && currentUser.isAdmin) {
                        final result = await showStatusPickerDialog(
                          context: context,
                          currentStatus: message.status,
                          currentNote: message.statusNote,
                          strings: strings,
                        );
                        if (result != null) {
                          onStatusChanged(result);
                        }
                      } else if (value == 'report' && !message.isReported) {
                        onReportTap();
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
                                  color: theme.colorScheme.primary,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(strings.changeStatus),
                              ],
                            ),
                          ),
                        );
                      }
                      if (canDelete) {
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
              const SizedBox(height: 6),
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
                      strings.categoryLabel(message.category),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  if (message.isReported)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.amber.withAlpha(35),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        strings.reportedBadge,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber.shade800,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                message.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  height: 1.25,
                ),
              ),
              if (message.content.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  message.content,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDark ? Colors.grey.shade300 : Colors.grey.shade800,
                    height: 1.4,
                  ),
                  maxLines: 5,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (message.attachment != null) ...[
                const SizedBox(height: 10),
                AttachmentPreview(
                  attachment: message.attachment!,
                  maxImageHeight: 220,
                  openDocumentLabel: strings.openDocument,
                ),
              ],
              if (message.statusNote != null &&
                  message.statusNote!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                StatusNoteBanner(
                  status: message.status,
                  title: strings.officialNoteTitle,
                  note: message.statusNote!,
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: message.userVote != 0
                          ? theme.colorScheme.primary.withAlpha(24)
                          : (isDark
                              ? Colors.grey.shade900
                              : Colors.grey.shade100),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: strings.upvoteTooltip,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 30,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          icon: Icon(
                            message.userVote == 1
                                ? Icons.arrow_upward_rounded
                                : Icons.arrow_upward_outlined,
                            size: 16,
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
                            fontSize: 12,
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
                          tooltip: strings.downvoteTooltip,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 30,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          icon: Icon(
                            message.userVote == -1
                                ? Icons.arrow_downward_rounded
                                : Icons.arrow_downward_outlined,
                            size: 16,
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
                  const SizedBox(width: 8),
                  Material(
                    color: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: onCommentTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 15,
                              color: isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade700,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${message.totalCommentCount}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.grey.shade300
                                    : Colors.grey.shade800,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              strings.comment,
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
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: isBookmarked
                        ? strings.removeBookmarkTooltip
                        : strings.bookmarkTooltip,
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 32,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    icon: Icon(
                      isBookmarked
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      size: 19,
                      color: isBookmarked
                          ? theme.colorScheme.primary
                          : (isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade700),
                    ),
                    onPressed: onBookmarkTap,
                  ),
                  IconButton(
                    tooltip: strings.shareTooltip,
                    constraints: const BoxConstraints(
                      minWidth: 34,
                      minHeight: 32,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    icon: Icon(
                      Icons.share_outlined,
                      size: 18,
                      color:
                          isDark ? Colors.grey.shade400 : Colors.grey.shade700,
                    ),
                    onPressed: onShareTap,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
