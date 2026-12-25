import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/forum_badges.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../feed/domain/models/forum_message.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

class CommentTreeTile extends ConsumerWidget {
  final ForumComment comment;
  final int depth;
  final Set<String> collapsedIds;
  final ValueChanged<String> onToggleCollapse;
  final ValueChanged<ForumComment> onReplyTap;
  final ValueChanged<ForumComment> onLikeTap;
  final ValueChanged<ForumComment> onDeleteTap;
  final ValueChanged<ForumComment> onReportTap;

  const CommentTreeTile({
    super.key,
    required this.comment,
    this.depth = 0,
    required this.collapsedIds,
    required this.onToggleCollapse,
    required this.onReplyTap,
    required this.onLikeTap,
    required this.onDeleteTap,
    required this.onReportTap,
  });

  static const List<Color> _threadColors = [
    AppTheme.aguRed,
    Colors.blue,
    Colors.teal,
    Colors.purple,
    Colors.amber,
  ];

  Color _lineColorForDepth(int d, bool isDark) {
    if (d == 0) {
      return isDark ? Colors.grey.shade700 : Colors.grey.shade300;
    }
    return _threadColors[(d - 1) % _threadColors.length].withAlpha(170);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final strings = ref.watch(stringsProvider);
    final currentUser = ref.watch(currentUserProvider);
    final isAuthor = currentUser.owns(
      authorId: comment.authorId,
      authorName: comment.author,
    );
    final canDelete = currentUser.isAdmin || isAuthor;
    final isCollapsed = collapsedIds.contains(comment.id);
    final indentColor = _lineColorForDepth(depth, isDark);
    final avatarColor =
        parseHexColor(comment.authorAvatar) ?? theme.colorScheme.primary;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isCollapsed)
          _CollapsedHeader(
            comment: comment,
            isDark: isDark,
            collapsedLabel: strings.collapsedComments(comment.subtreeCount),
            onTap: () => onToggleCollapse(comment.id),
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onToggleCollapse(comment.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 11,
                          backgroundColor: avatarColor.withAlpha(40),
                          child: Text(
                            comment.author.isNotEmpty
                                ? comment.author[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: avatarColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          comment.author,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        if (comment.authorIsVerified) ...[
                          const SizedBox(width: 5),
                          VerifiedAguBadge(
                            label: strings.verifiedAguShort,
                            tooltip: strings.verifiedAguBadge,
                          ),
                        ],
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '• ${comment.timeAgo}',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade600,
                            ),
                          ),
                        ),
                        if (comment.isReported) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: Colors.amber.withAlpha(35),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              strings.reportedBadge,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.amber.shade800,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 4),
                        Icon(
                          Icons.unfold_less_rounded,
                          size: 16,
                          color: Colors.grey.shade500,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.more_vert,
                  size: 18,
                  color: Colors.grey.shade500,
                ),
                onSelected: (value) {
                  if (value == 'delete' && canDelete) {
                    onDeleteTap(comment);
                  } else if (value == 'report' && !comment.isReported) {
                    onReportTap(comment);
                  }
                },
                itemBuilder: (context) {
                  final items = <PopupMenuEntry<String>>[];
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
                        enabled: !comment.isReported,
                        child: Row(
                          children: [
                            Icon(
                              Icons.flag_outlined,
                              color: comment.isReported
                                  ? Colors.grey
                                  : Colors.amber.shade800,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              comment.isReported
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
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 6),
            child: Text(
              comment.text,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                height: 1.38,
              ),
            ),
          ),
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onLikeTap(comment),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        comment.isLiked
                            ? Icons.arrow_upward_rounded
                            : Icons.arrow_upward_outlined,
                        size: 15,
                        color: comment.isLiked
                            ? theme.colorScheme.primary
                            : (isDark
                                ? Colors.grey.shade400
                                : Colors.grey.shade600),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${comment.likes}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: comment.isLiked
                              ? theme.colorScheme.primary
                              : (isDark
                                  ? Colors.grey.shade400
                                  : Colors.grey.shade700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onReplyTap(comment),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.reply_rounded,
                        size: 15,
                        color: isDark
                            ? Colors.grey.shade400
                            : Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        strings.reply,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (comment.replies.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                children: comment.replies
                    .map(
                      (reply) => CommentTreeTile(
                        key: ValueKey(reply.id),
                        comment: reply,
                        depth: depth + 1,
                        collapsedIds: collapsedIds,
                        onToggleCollapse: onToggleCollapse,
                        onReplyTap: onReplyTap,
                        onLikeTap: onLikeTap,
                        onDeleteTap: onDeleteTap,
                        onReportTap: onReportTap,
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ],
    );

    if (depth == 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: content,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onToggleCollapse(comment.id),
              child: Container(
                width: 18,
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 2,
                  margin: const EdgeInsets.only(left: 5),
                  decoration: BoxDecoration(
                    color: indentColor,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
            ),
            Expanded(child: content),
          ],
        ),
      ),
    );
  }
}

class _CollapsedHeader extends StatelessWidget {
  final ForumComment comment;
  final bool isDark;
  final String collapsedLabel;
  final VoidCallback onTap;

  const _CollapsedHeader({
    required this.comment,
    required this.isDark,
    required this.collapsedLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              Icons.add_circle_outline_rounded,
              size: 15,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 6),
            Text(
              comment.author,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '• ${comment.timeAgo} • $collapsedLabel',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
