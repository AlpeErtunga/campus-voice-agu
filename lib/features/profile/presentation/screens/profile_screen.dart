import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/forum_badges.dart';
import '../../../../core/widgets/responsive_body.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../feed/domain/models/forum_message.dart';
import '../../../feed/presentation/providers/feed_provider.dart';
import '../../../post_detail/presentation/screens/post_detail_screen.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

class _UserCommentEntry {
  final ForumMessage post;
  final ForumComment comment;

  const _UserCommentEntry({required this.post, required this.comment});
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _collectUserComments(
    ForumUser user,
    ForumMessage post,
    List<ForumComment> comments,
    List<_UserCommentEntry> out,
  ) {
    for (final c in comments) {
      if (user.owns(authorId: c.authorId, authorName: c.author)) {
        out.add(_UserCommentEntry(post: post, comment: c));
      }
      if (c.replies.isNotEmpty) {
        _collectUserComments(user, post, c.replies, out);
      }
    }
  }

  Future<void> _showEditNicknameDialog(
    BuildContext context,
    WidgetRef ref,
    String currentUsername,
  ) async {
    final strings = ref.read(stringsProvider);
    final initial = currentUsername.startsWith('u/')
        ? currentUsername.substring(2)
        : currentUsername;
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _EditNicknameDialog(
        initialValue: initial,
        title: strings.editNickname,
        labelText: strings.nicknameLabel,
        cancelLabel: strings.cancel,
        saveLabel: strings.save,
      ),
    );

    if (updated == null || !context.mounted) return;
    if (updated.length < 2) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(strings.invalidNickname)));
      return;
    }

    try {
      await ref.read(authProvider.notifier).updateNickname(updated);
      await ref.read(feedProvider.notifier).refresh();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(strings.nicknameUpdated)));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(strings.operationFailed('$e'))));
      }
    }
  }

  void _openPost(BuildContext context, String postId) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PostDetailScreen(messageId: postId)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final auth = ref.watch(authProvider);
    final user = auth.user;
    final messages = ref.watch(feedProvider).valueOrNull ?? const <ForumMessage>[];
    final bookmarkedIds = ref.watch(bookmarksProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final myPosts = messages
        .where((m) => user.owns(authorId: m.authorId, authorName: m.author))
        .toList();
    final myComments = <_UserCommentEntry>[];
    for (final post in messages) {
      _collectUserComments(user, post, post.comments, myComments);
    }
    final savedPosts =
        messages.where((m) => bookmarkedIds.contains(m.id)).toList();

    final postKarma = myPosts.fold<int>(0, (sum, m) => sum + m.score);
    final commentKarma =
        myComments.fold<int>(0, (sum, entry) => sum + entry.comment.likes);
    final totalKarma = postKarma + commentKarma;
    final avatarColor =
        parseHexColor(user.avatarColor) ?? theme.colorScheme.primary;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            strings.profile,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: ResponsiveBody(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: avatarColor.withAlpha(42),
                              child: Text(
                                user.username.isNotEmpty
                                    ? user.username[0].toUpperCase()
                                    : '?',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: avatarColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        user.username,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (user.isVerifiedAgu)
                                        VerifiedAguBadge(
                                          label: strings.verifiedAguShort,
                                          tooltip: strings.verifiedAguBadge,
                                        ),
                                      if (user.isAdmin)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme.colorScheme.primary
                                                .withAlpha(32),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            strings.adminBadge,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: theme.colorScheme.primary,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (auth.isLoggedIn)
                              IconButton(
                                tooltip: strings.editNickname,
                                icon: const Icon(Icons.edit_outlined, size: 20),
                                onPressed: () => _showEditNicknameDialog(
                                  context,
                                  ref,
                                  user.username,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _StatPill(
                                label: strings.totalKarma,
                                value: '$totalKarma',
                                icon: Icons.arrow_upward_rounded,
                                color: theme.colorScheme.primary,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _StatPill(
                                label: strings.myPostsTab,
                                value: '${myPosts.length}',
                                icon: Icons.article_outlined,
                                color: Colors.teal,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _StatPill(
                                label: strings.myCommentsTab,
                                value: '${myComments.length}',
                                icon: Icons.chat_bubble_outline,
                                color: Colors.indigo,
                                isDark: isDark,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              TabBar(
                tabs: [
                  Tab(text: '${strings.myPostsTab} (${myPosts.length})'),
                  Tab(text: '${strings.myCommentsTab} (${myComments.length})'),
                  Tab(text: '${strings.savedTab} (${savedPosts.length})'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    // My Posts
                    myPosts.isEmpty
                        ? Center(
                            child: Text(
                              strings.noUserPosts,
                              style: const TextStyle(color: Colors.grey),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: myPosts.length,
                            itemBuilder: (context, index) {
                              final post = myPosts[index];
                              return _CompactPostTile(
                                post: post,
                                categoryLabel:
                                    strings.categoryLabel(post.category),
                                statusLabel: strings.statusLabel(post.status),
                                onTap: () => _openPost(context, post.id),
                              );
                            },
                          ),
                    // My Comments
                    myComments.isEmpty
                        ? Center(
                            child: Text(
                              strings.noUserComments,
                              style: const TextStyle(color: Colors.grey),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: myComments.length,
                            itemBuilder: (context, index) {
                              final entry = myComments[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  onTap: () => _openPost(context, entry.post.id),
                                  title: Text(
                                    entry.comment.text,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      '${entry.post.title} • ${entry.comment.timeAgo} • ♥ ${entry.comment.likes}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                    // Saved Posts
                    savedPosts.isEmpty
                        ? Center(
                            child: Text(
                              strings.noSavedPosts,
                              style: const TextStyle(color: Colors.grey),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: savedPosts.length,
                            itemBuilder: (context, index) {
                              final post = savedPosts[index];
                              return _CompactPostTile(
                                post: post,
                                categoryLabel:
                                    strings.categoryLabel(post.category),
                                statusLabel: strings.statusLabel(post.status),
                                trailing: IconButton(
                                  tooltip: strings.removeBookmarkTooltip,
                                  icon: Icon(
                                    Icons.bookmark_rounded,
                                    color: theme.colorScheme.primary,
                                  ),
                                  onPressed: () => ref
                                      .read(bookmarksProvider.notifier)
                                      .toggle(post.id),
                                ),
                                onTap: () => _openPost(context, post.id),
                              );
                            },
                          ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool isDark;

  const _StatPill({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactPostTile extends StatelessWidget {
  final ForumMessage post;
  final String categoryLabel;
  final String statusLabel;
  final VoidCallback onTap;
  final Widget? trailing;

  const _CompactPostTile({
    required this.post,
    required this.categoryLabel,
    required this.statusLabel,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        title: Text(
          post.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(status: post.status, label: statusLabel),
              Text(
                '$categoryLabel • ${post.score} ↑ • ${post.totalCommentCount} 💬',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        trailing: trailing,
      ),
    );
  }
}

class _EditNicknameDialog extends StatefulWidget {
  final String initialValue;
  final String title;
  final String labelText;
  final String cancelLabel;
  final String saveLabel;

  const _EditNicknameDialog({
    required this.initialValue,
    required this.title,
    required this.labelText,
    required this.cancelLabel,
    required this.saveLabel,
  });

  @override
  State<_EditNicknameDialog> createState() => _EditNicknameDialogState();
}

class _EditNicknameDialogState extends State<_EditNicknameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: widget.labelText,
          prefixText: 'u/',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: Text(widget.saveLabel),
        ),
      ],
    );
  }
}
