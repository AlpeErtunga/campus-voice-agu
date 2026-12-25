import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/responsive_body.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../../../post_detail/presentation/screens/post_detail_screen.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../../data/forum_repository.dart';
import '../../domain/models/forum_message.dart';
import '../providers/feed_provider.dart';
import '../widgets/add_message_sheet.dart';
import '../widgets/message_card.dart';

class ForumHomeScreen extends ConsumerWidget {
  const ForumHomeScreen({super.key});

  void _showSnackBar(BuildContext context, SnackBar snackBar) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(snackBar);
  }

  void _openLogin(BuildContext context) {
    ScaffoldMessenger.of(context).clearSnackBars();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  void _showVerifyRequired(BuildContext context, WidgetRef ref) {
    final strings = ref.read(stringsProvider);
    _showSnackBar(
      context,
      SnackBar(
        content: Text(strings.verifyToVoteOrReport),
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: strings.signInTab,
          onPressed: () => _openLogin(context),
        ),
      ),
    );
  }

  Future<void> _runFeedAction(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action, {
    String? successMessage,
  }) async {
    final strings = ref.read(stringsProvider);
    try {
      await action();
      if (successMessage != null && context.mounted) {
        _showSnackBar(
          context,
          SnackBar(
            content: Text(successMessage),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } on VerificationRequiredException {
      if (context.mounted) {
        _showVerifyRequired(context, ref);
      }
    } catch (e) {
      if (context.mounted) {
        _showSnackBar(
          context,
          SnackBar(content: Text(strings.operationFailed('$e'))),
        );
      }
    }
  }

  void _openAddMessagePanel(BuildContext context, WidgetRef ref) {
    final strings = ref.read(stringsProvider);
    final currentUser = ref.read(currentUserProvider);
    if (!currentUser.isVerifiedAgu) {
      _showVerifyRequired(context, ref);
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return AddMessageSheet(
          onMessageSubmitted: ({
            required String author,
            required String authorId,
            required bool authorIsVerified,
            required String category,
            required String title,
            required String content,
            PendingAttachment? attachment,
          }) async {
            try {
              await ref.read(feedProvider.notifier).addMessage(
                    author: author,
                    authorId: authorId,
                    authorIsVerified: authorIsVerified,
                    category: category,
                    title: title,
                    content: content,
                    attachment: attachment,
                  );
              if (context.mounted) {
                _showSnackBar(
                  context,
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 8),
                        Text(strings.messagePosted),
                      ],
                    ),
                    backgroundColor: Colors.green.shade700,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
              return true;
            } on CooldownActiveException {
              if (context.mounted) {
                _showSnackBar(
                  context,
                  SnackBar(
                    content: Text(strings.cooldownWarning),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
              return false;
            } catch (e) {
              if (context.mounted) {
                _showSnackBar(
                  context,
                  SnackBar(content: Text(strings.operationFailed('$e'))),
                );
              }
              return false;
            }
          },
        );
      },
    );
  }

  void _openPostDetail(BuildContext context, String messageId) {
    ScaffoldMessenger.of(context).clearSnackBars();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(messageId: messageId),
      ),
    );
  }

  void _openSettings(BuildContext context) {
    ScaffoldMessenger.of(context).clearSnackBars();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SettingsScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final feedAsync = ref.watch(filteredFeedProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final sortOrder = ref.watch(feedSortOrderProvider);
    final strings = ref.watch(stringsProvider);
    final isLoggedIn = ref.watch(authProvider.select((s) => s.isLoggedIn));

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.campaign_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              strings.appTitle,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 19,
              ),
            ),
          ],
        ),
        actions: [
          if (!isLoggedIn)
            Padding(
              padding: const EdgeInsets.only(right: 4.0),
              child: FilledButton.tonalIcon(
                onPressed: () => _openLogin(context),
                icon: const Icon(Icons.login_rounded, size: 17),
                label: Text(strings.signInTab),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          IconButton(
            tooltip: strings.settingsTooltip,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _openSettings(context),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton.filledTonal(
              tooltip: strings.addMessageTooltip,
              icon: const Icon(Icons.add, size: 24),
              style: IconButton.styleFrom(
                backgroundColor: theme.colorScheme.primaryContainer,
                foregroundColor: theme.colorScheme.onPrimaryContainer,
              ),
              onPressed: () => _openAddMessagePanel(context, ref),
            ),
          ),
        ],
      ),
      body: ResponsiveBody(
        child: Column(
          children: [
            _FilterAndSortBar(
              selectedCategory: selectedCategory,
              sortOrder: sortOrder,
              onCategorySelected: (cat) =>
                  ref.read(selectedCategoryProvider.notifier).state = cat,
              onSortChanged: (order) =>
                  ref.read(feedSortOrderProvider.notifier).state = order,
            ),
            const Divider(height: 1),
            Expanded(
              child: feedAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline,
                          size: 48, color: Colors.red),
                      const SizedBox(height: 12),
                      Text('$err'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () =>
                            ref.read(feedProvider.notifier).refresh(),
                        child: Text(strings.retry),
                      ),
                    ],
                  ),
                ),
                data: (messages) {
                  if (messages.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.mark_chat_unread_outlined,
                              size: 64,
                              color: Colors.grey.withAlpha(120),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              selectedCategory == ForumCategories.all
                                  ? strings.noMessagesTitle
                                  : strings.noCategoryMessages,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              strings.noMessagesSubtitle,
                              style: const TextStyle(color: Colors.grey),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () =>
                                  _openAddMessagePanel(context, ref),
                              icon: const Icon(Icons.add),
                              label: Text(strings.addFirstMessage),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () => ref.read(feedProvider.notifier).refresh(),
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        final isVerified = ref.read(currentUserProvider).isVerifiedAgu;
                        void showVerifyWarning() =>
                            _showVerifyRequired(context, ref);

                        return MessageCard(
                          key: ValueKey(message.id),
                          message: message,
                          onUpvote: () {
                            if (!isVerified) {
                              showVerifyWarning();
                              return;
                            }
                            _runFeedAction(
                              context,
                              ref,
                              () => ref
                                  .read(feedProvider.notifier)
                                  .voteMessage(messageId: message.id, vote: 1),
                            );
                          },
                          onDownvote: () {
                            if (!isVerified) {
                              showVerifyWarning();
                              return;
                            }
                            _runFeedAction(
                              context,
                              ref,
                              () => ref
                                  .read(feedProvider.notifier)
                                  .voteMessage(messageId: message.id, vote: -1),
                            );
                          },
                          onCommentTap: () =>
                              _openPostDetail(context, message.id),
                          onDeleteTap: () => _runFeedAction(
                            context,
                            ref,
                            () => ref
                                .read(feedProvider.notifier)
                                .deleteMessage(message.id),
                          ),
                          onReportTap: () {
                            if (!isVerified) {
                              showVerifyWarning();
                              return;
                            }
                            _runFeedAction(
                              context,
                              ref,
                              () => ref
                                  .read(feedProvider.notifier)
                                  .reportMessage(message.id),
                              successMessage: strings.reportSubmitted,
                            );
                          },
                          onStatusChanged: (status) => _runFeedAction(
                            context,
                            ref,
                            () => ref
                                .read(feedProvider.notifier)
                                .updateMessageStatus(
                                  messageId: message.id,
                                  status: status,
                                ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterAndSortBar extends ConsumerWidget {
  final String selectedCategory;
  final FeedSortOrder sortOrder;
  final ValueChanged<String> onCategorySelected;
  final ValueChanged<FeedSortOrder> onSortChanged;

  const _FilterAndSortBar({
    required this.selectedCategory,
    required this.sortOrder,
    required this.onCategorySelected,
    required this.onSortChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final strings = ref.watch(stringsProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ForumCategories.filterCategories.map((cat) {
                final isSelected = cat == selectedCategory;
                return Padding(
                  padding: const EdgeInsets.only(right: 6.0),
                  child: ChoiceChip(
                    label: Text(strings.categoryLabel(cat)),
                    selected: isSelected,
                    visualDensity: VisualDensity.compact,
                    selectedColor: theme.colorScheme.primary.withAlpha(36),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? theme.colorScheme.primary : null,
                    ),
                    onSelected: (_) => onCategorySelected(cat),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              ChoiceChip(
                avatar: const Icon(Icons.schedule_rounded, size: 15),
                label: Text(strings.sortNewest),
                selected: sortOrder == FeedSortOrder.newest,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onSortChanged(FeedSortOrder.newest),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                avatar: const Icon(Icons.trending_up_rounded, size: 15),
                label: Text(strings.sortTop),
                selected: sortOrder == FeedSortOrder.top,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => onSortChanged(FeedSortOrder.top),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
