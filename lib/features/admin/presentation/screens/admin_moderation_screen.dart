import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/color_utils.dart';
import '../../../../core/widgets/forum_badges.dart';
import '../../../../core/widgets/responsive_body.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../feed/domain/models/forum_message.dart';
import '../../../feed/presentation/providers/feed_provider.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

class AdminModerationScreen extends ConsumerStatefulWidget {
  const AdminModerationScreen({super.key});

  @override
  ConsumerState<AdminModerationScreen> createState() =>
      _AdminModerationScreenState();
}

class _AdminModerationScreenState extends ConsumerState<AdminModerationScreen> {
  List<ForumReport> _reports = const [];
  List<ModerationProfile> _profiles = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final notifier = ref.read(feedProvider.notifier);
      final results = await Future.wait([
        notifier.getReports(),
        notifier.getProfiles(),
      ]);
      if (!mounted) return;
      setState(() {
        _reports = results[0] as List<ForumReport>;
        _profiles = results[1] as List<ModerationProfile>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _dismissReport(ForumReport report) async {
    final strings = ref.read(stringsProvider);
    try {
      await ref.read(feedProvider.notifier).dismissReport(report.id);
      _showSnack(strings.reportDismissed);
      await _loadData();
    } catch (e) {
      _showSnack(strings.operationFailed('$e'));
    }
  }

  Future<void> _deleteReportedContent(ForumReport report) async {
    final strings = ref.read(stringsProvider);
    final isPost = report.targetType == 'post';
    final confirmed = await showDeleteConfirmDialog(
      context: context,
      title: strings.confirmDeleteTitle,
      message: isPost
          ? strings.confirmDeletePostBody
          : strings.confirmDeleteCommentBody,
      strings: strings,
    );
    if (!confirmed || !mounted) return;

    try {
      final notifier = ref.read(feedProvider.notifier);
      if (isPost) {
        await notifier.deleteMessage(report.targetId);
      } else if (report.postId != null) {
        await notifier.deleteComment(
          messageId: report.postId!,
          commentId: report.targetId,
        );
      }
      await notifier.dismissReport(report.id);
      _showSnack(isPost ? strings.postDeletedUndo : strings.commentDeletedUndo);
      await _loadData();
    } catch (e) {
      _showSnack(strings.operationFailed('$e'));
    }
  }

  Future<void> _setBanned(String userId, bool banned) async {
    final strings = ref.read(stringsProvider);
    try {
      await ref
          .read(feedProvider.notifier)
          .setUserBanned(userId: userId, banned: banned);
      _showSnack(
        banned ? strings.userBannedSuccess : strings.userUnbannedSuccess,
      );
      await _loadData();
    } catch (e) {
      _showSnack(strings.operationFailed('$e'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final currentUser = ref.watch(currentUserProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (!currentUser.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.moderationPanel)),
        body: Center(child: Text(strings.accountBannedMessage)),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            strings.moderationPanel,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadData,
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: '${strings.reportsTab} (${_reports.length})'),
              Tab(text: '${strings.usersTab} (${_profiles.length})'),
            ],
          ),
        ),
        body: ResponsiveBody(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 40,
                              color: Colors.red,
                            ),
                            const SizedBox(height: 10),
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _loadData,
                              child: Text(strings.retry),
                            ),
                          ],
                        ),
                      ),
                    )
                  : TabBarView(
                      children: [
                        // Reports tab
                        _reports.isEmpty
                            ? Center(
                                child: Text(
                                  strings.noReports,
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              )
                            : RefreshIndicator(
                                onRefresh: _loadData,
                                child: ListView.builder(
                                  padding: const EdgeInsets.all(12),
                                  itemCount: _reports.length,
                                  itemBuilder: (context, index) {
                                    final report = _reports[index];
                                    final isPost = report.targetType == 'post';
                                    final canBanAuthor =
                                        report.targetAuthorId != null &&
                                            report.targetAuthorId!.isNotEmpty &&
                                            report.targetAuthorId !=
                                                currentUser.id;

                                    return Card(
                                      margin: const EdgeInsets.only(bottom: 10),
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: (isPost
                                                            ? theme.colorScheme
                                                                .primary
                                                            : Colors.indigo)
                                                        .withAlpha(30),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  child: Text(
                                                    isPost
                                                        ? strings.targetTypePost
                                                        : strings
                                                            .targetTypeComment,
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: isPost
                                                          ? theme.colorScheme
                                                              .primary
                                                          : Colors.indigo,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    '${strings.reportedBy(report.reporterName)} • ${report.timeAgo}',
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color:
                                                          Colors.grey.shade500,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              report.reason,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Container(
                                              width: double.infinity,
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: isDark
                                                    ? Colors.grey.shade900
                                                    : Colors.grey.shade100,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  if (report.targetAuthorName !=
                                                      null)
                                                    Text(
                                                      report.targetAuthorName!,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  Text(
                                                    report.targetPreview
                                                            .trim()
                                                            .isEmpty
                                                        ? strings
                                                            .deletedContentFallback
                                                        : report.targetPreview,
                                                    maxLines: 3,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                        fontSize: 13),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 6,
                                              children: [
                                                FilledButton.tonalIcon(
                                                  style: FilledButton.styleFrom(
                                                    foregroundColor: Colors.red,
                                                  ),
                                                  onPressed: () =>
                                                      _deleteReportedContent(
                                                          report),
                                                  icon: const Icon(
                                                    Icons.delete_outline,
                                                    size: 16,
                                                  ),
                                                  label: Text(
                                                      strings.deleteContent),
                                                ),
                                                OutlinedButton(
                                                  onPressed: () =>
                                                      _dismissReport(report),
                                                  child: Text(
                                                      strings.dismissReport),
                                                ),
                                                if (canBanAuthor)
                                                  TextButton.icon(
                                                    onPressed: () => _setBanned(
                                                      report.targetAuthorId!,
                                                      true,
                                                    ),
                                                    icon: const Icon(
                                                      Icons.block_rounded,
                                                      size: 16,
                                                      color: Colors.red,
                                                    ),
                                                    label: Text(
                                                      strings.banUser,
                                                      style: const TextStyle(
                                                        color: Colors.red,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                        // Users tab
                        _profiles.isEmpty
                            ? Center(
                                child: Text(
                                  strings.noUsers,
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              )
                            : RefreshIndicator(
                                onRefresh: _loadData,
                                child: ListView.builder(
                                  padding: const EdgeInsets.all(12),
                                  itemCount: _profiles.length,
                                  itemBuilder: (context, index) {
                                    final profile = _profiles[index];
                                    final isSelf = profile.id == currentUser.id;
                                    final isProfileAdmin =
                                        profile.role == 'admin';
                                    final avatarColor =
                                        parseHexColor(profile.avatarColor) ??
                                            theme.colorScheme.primary;

                                    return Card(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      child: ListTile(
                                        leading: CircleAvatar(
                                          backgroundColor:
                                              avatarColor.withAlpha(40),
                                          child: Text(
                                            profile.nickname.isNotEmpty
                                                ? profile.nickname[0]
                                                    .toUpperCase()
                                                : '?',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: avatarColor,
                                            ),
                                          ),
                                        ),
                                        title: Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              profile.nickname,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            if (profile.isVerifiedAgu)
                                              VerifiedAguBadge(
                                                label: strings.verifiedAguShort,
                                                tooltip:
                                                    strings.verifiedAguBadge,
                                              ),
                                            if (isProfileAdmin)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: theme
                                                      .colorScheme.primary
                                                      .withAlpha(32),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  strings.adminBadge,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: theme
                                                        .colorScheme.primary,
                                                  ),
                                                ),
                                              ),
                                            if (profile.isBanned)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      Colors.red.withAlpha(35),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  strings.bannedBadge,
                                                  style: const TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.red,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        trailing: (!isSelf && !isProfileAdmin)
                                            ? TextButton(
                                                onPressed: () => _setBanned(
                                                  profile.id,
                                                  !profile.isBanned,
                                                ),
                                                style: TextButton.styleFrom(
                                                  foregroundColor:
                                                      profile.isBanned
                                                          ? Colors.green
                                                          : Colors.red,
                                                ),
                                                child: Text(
                                                  profile.isBanned
                                                      ? strings.unbanUser
                                                      : strings.banUser,
                                                ),
                                              )
                                            : null,
                                      ),
                                    );
                                  },
                                ),
                              ),
                      ],
                    ),
        ),
      ),
    );
  }
}
