import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/forum_badges.dart';
import '../../../../core/widgets/responsive_body.dart';
import '../../../admin/presentation/screens/admin_moderation_screen.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../../../post_detail/presentation/screens/post_detail_screen.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../../settings/presentation/screens/settings_screen.dart';
import '../../data/forum_repository.dart';
import '../../domain/models/forum_message.dart';
import '../providers/feed_provider.dart';
import '../widgets/add_message_sheet.dart';
import '../widgets/message_card.dart';

class ForumHomeScreen extends ConsumerStatefulWidget {
  const ForumHomeScreen({super.key});

  @override
  ConsumerState<ForumHomeScreen> createState() => _ForumHomeScreenState();
}

class _ForumHomeScreenState extends ConsumerState<ForumHomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSnackBar(SnackBar snackBar) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(snackBar);
  }

  void _openLogin() {
    ScaffoldMessenger.of(context).clearSnackBars();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  void _showVerifyRequired() {
    final strings = ref.read(stringsProvider);
    _showSnackBar(
      SnackBar(
        content: Text(strings.verifyToVoteOrReport),
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: strings.signInTab,
          onPressed: _openLogin,
        ),
      ),
    );
  }

  Future<void> _runFeedAction(
    Future<void> Function() action, {
    String? successMessage,
  }) async {
    final strings = ref.read(stringsProvider);
    try {
      await action();
      if (successMessage != null && mounted) {
        _showSnackBar(
          SnackBar(
            content: Text(successMessage),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } on VerificationRequiredException {
      if (mounted) _showVerifyRequired();
    } catch (e) {
      if (mounted) {
        _showSnackBar(
          SnackBar(content: Text(strings.operationFailed('$e'))),
        );
      }
    }
  }

  Future<void> _confirmAndDeletePost(ForumMessage message) async {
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

    notifier.scheduleDeleteMessage(
      message.id,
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
              notifier.undoDeleteMessage(message.id);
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

  Future<void> _confirmAndReportPost(ForumMessage message) async {
    final isVerified = ref.read(currentUserProvider).isVerifiedAgu;
    if (!isVerified) {
      _showVerifyRequired();
      return;
    }
    final strings = ref.read(stringsProvider);
    final reason = await showReportDialog(context: context, strings: strings);
    if (reason == null || !mounted) return;

    await _runFeedAction(
      () => ref
          .read(feedProvider.notifier)
          .reportMessage(message.id, reason: reason),
      successMessage: strings.reportSubmitted,
    );
  }

  Future<void> _sharePost(ForumMessage message) async {
    final strings = ref.read(stringsProvider);
    final shareText =
        '${message.title}\nhttps://alpeertunga.github.io/campus-voice-agu/#/post/${message.id}';
    await Clipboard.setData(ClipboardData(text: shareText));
    if (mounted) {
      _showSnackBar(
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
      _showSnackBar(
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

  void _openAddMessagePanel() {
    final strings = ref.read(stringsProvider);
    final currentUser = ref.read(currentUserProvider);
    if (!currentUser.isVerifiedAgu) {
      _showVerifyRequired();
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
              if (mounted) {
                _showSnackBar(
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
              if (mounted) {
                _showSnackBar(
                  SnackBar(
                    content: Text(strings.cooldownWarning),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
              return false;
            } catch (e) {
              if (mounted) {
                _showSnackBar(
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

  void _openPostDetail(String messageId) {
    ScaffoldMessenger.of(context).clearSnackBars();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(messageId: messageId),
      ),
    );
  }

  void _openSettings() {
    ScaffoldMessenger.of(context).clearSnackBars();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const SettingsScreen(),
      ),
    );
  }

  void _openProfile() {
    ScaffoldMessenger.of(context).clearSnackBars();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ProfileScreen(),
      ),
    );
  }

  void _openModeration() {
    ScaffoldMessenger.of(context).clearSnackBars();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AdminModerationScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final feedAsync = ref.watch(filteredFeedProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final sortOrder = ref.watch(feedSortOrderProvider);
    final searchQuery = ref.watch(searchQueryProvider);
    final visibleLimit = ref.watch(visiblePostLimitProvider);
    final bookmarks = ref.watch(bookmarksProvider);
    final strings = ref.watch(stringsProvider);
    final auth = ref.watch(authProvider);
    final isLoggedIn = auth.isLoggedIn;
    final currentUser = auth.user;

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
            Flexible(
              child: Text(
                strings.appTitle,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 19,
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (!isLoggedIn)
            Padding(
              padding: const EdgeInsets.only(right: 4.0),
              child: FilledButton.tonalIcon(
                onPressed: _openLogin,
                icon: const Icon(Icons.login_rounded, size: 17),
                label: Text(strings.signInTab),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          if (isLoggedIn)
            IconButton(
              tooltip: strings.profile,
              icon: const Icon(Icons.person_outline_rounded),
              onPressed: _openProfile,
            ),
          if (isLoggedIn && currentUser.isAdmin)
            IconButton(
              tooltip: strings.moderationPanel,
              icon: const Icon(Icons.admin_panel_settings_outlined),
              onPressed: _openModeration,
            ),
          IconButton(
            tooltip: strings.settingsTooltip,
            icon: const Icon(Icons.settings_outlined),
            onPressed: _openSettings,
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
              onPressed: _openAddMessagePanel,
            ),
          ),
        ],
      ),
      body: ResponsiveBody(
        child: Column(
          children: [
            _FilterAndSortBar(
              searchController: _searchController,
              searchQuery: searchQuery,
              selectedCategory: selectedCategory,
              sortOrder: sortOrder,
              onSearchChanged: (value) {
                ref.read(searchQueryProvider.notifier).state = value;
                ref.read(visiblePostLimitProvider.notifier).state =
                    kDefaultFeedPageSize;
              },
              onClearSearch: () {
                _searchController.clear();
                ref.read(searchQueryProvider.notifier).state = '';
                ref.read(visiblePostLimitProvider.notifier).state =
                    kDefaultFeedPageSize;
              },
              onCategorySelected: (cat) {
                ref.read(selectedCategoryProvider.notifier).state = cat;
                ref.read(visiblePostLimitProvider.notifier).state =
                    kDefaultFeedPageSize;
              },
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
                    final emptyTitle = searchQuery.trim().isNotEmpty
                        ? strings.noSearchResults
                        : (selectedCategory == ForumCategories.all
                            ? strings.noMessagesTitle
                            : strings.noCategoryMessages);
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              searchQuery.trim().isNotEmpty
                                  ? Icons.search_off_rounded
                                  : Icons.mark_chat_unread_outlined,
                              size: 64,
                              color: Colors.grey.withAlpha(120),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              emptyTitle,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            if (searchQuery.trim().isEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                strings.noMessagesSubtitle,
                                style: const TextStyle(color: Colors.grey),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: _openAddMessagePanel,
                                icon: const Icon(Icons.add),
                                label: Text(strings.addFirstMessage),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }

                  final shownMessages = messages.length > visibleLimit
                      ? messages.sublist(0, visibleLimit)
                      : messages;
                  final hasMore = messages.length > shownMessages.length;

                  return RefreshIndicator(
                    onRefresh: () => ref.read(feedProvider.notifier).refresh(),
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: shownMessages.length + (hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (hasMore && index == shownMessages.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Column(
                              children: [
                                Text(
                                  strings.showingCount(
                                    shownMessages.length,
                                    messages.length,
                                  ),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    ref
                                        .read(visiblePostLimitProvider.notifier)
                                        .state += kDefaultFeedPageSize;
                                  },
                                  icon: const Icon(Icons.expand_more_rounded),
                                  label: Text(strings.loadMore),
                                ),
                              ],
                            ),
                          );
                        }

                        final message = shownMessages[index];
                        final isVerified =
                            ref.read(currentUserProvider).isVerifiedAgu;
                        final isBookmarked = bookmarks.contains(message.id);

                        return MessageCard(
                          key: ValueKey(message.id),
                          message: message,
                          isBookmarked: isBookmarked,
                          onUpvote: () {
                            if (!isVerified) {
                              _showVerifyRequired();
                              return;
                            }
                            _runFeedAction(
                              () => ref
                                  .read(feedProvider.notifier)
                                  .voteMessage(messageId: message.id, vote: 1),
                            );
                          },
                          onDownvote: () {
                            if (!isVerified) {
                              _showVerifyRequired();
                              return;
                            }
                            _runFeedAction(
                              () => ref
                                  .read(feedProvider.notifier)
                                  .voteMessage(messageId: message.id, vote: -1),
                            );
                          },
                          onCommentTap: () => _openPostDetail(message.id),
                          onBookmarkTap: () =>
                              _toggleBookmark(message.id, isBookmarked),
                          onShareTap: () => _sharePost(message),
                          onDeleteTap: () => _confirmAndDeletePost(message),
                          onReportTap: () => _confirmAndReportPost(message),
                          onStatusChanged: (result) => _runFeedAction(
                            () => ref
                                .read(feedProvider.notifier)
                                .updateMessageStatus(
                                  messageId: message.id,
                                  status: result.status,
                                  statusNote: result.note,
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
  final TextEditingController searchController;
  final String searchQuery;
  final String selectedCategory;
  final FeedSortOrder sortOrder;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onCategorySelected;
  final ValueChanged<FeedSortOrder> onSortChanged;

  const _FilterAndSortBar({
    required this.searchController,
    required this.searchQuery,
    required this.selectedCategory,
    required this.sortOrder,
    required this.onSearchChanged,
    required this.onClearSearch,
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
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: strings.searchHint,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: onClearSearch,
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 8),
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
