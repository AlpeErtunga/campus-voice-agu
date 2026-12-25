import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:untitled/features/auth/data/auth_service.dart';
import 'package:untitled/features/auth/presentation/providers/auth_provider.dart';
import 'package:untitled/features/feed/data/forum_repository.dart';
import 'package:untitled/features/feed/domain/models/forum_message.dart';
import 'package:untitled/features/feed/presentation/providers/feed_provider.dart';
import 'package:untitled/features/feed/presentation/widgets/add_message_sheet.dart';
import 'package:untitled/features/post_detail/presentation/widgets/comment_tree_tile.dart';
import 'package:untitled/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LocalForumRepository unit tests', () {
    test('persists posts, votes, statuses, reports, and nested comments',
        () async {
      final repo = LocalForumRepository();
      expect(await repo.getMessages(), isEmpty);

      final created = await repo.addMessage(
        author: 'u/tester',
        authorId: 'user_tester',
        authorIsVerified: true,
        category: 'Kütüphane',
        title: 'First Post',
        content: 'Hello world',
        attachment: PendingAttachment(
          bytes: Uint8List.fromList([1, 2, 3, 4]),
          name: 'schedule.pdf',
          type: AttachmentTypes.document,
          mimeType: 'application/pdf',
        ),
      );
      expect(created.category, 'Kütüphane');
      expect(created.status, PostStatuses.open);
      expect(created.authorIsVerified, isTrue);
      expect(created.attachment?.name, 'schedule.pdf');
      expect(created.attachment?.type, AttachmentTypes.document);
      expect(created.score, 0);
      expect(created.userVote, 0);

      // Upvote (+1) -> switch to Downvote (-1) -> toggle off (0)
      final upvoted = await repo.voteMessage(messageId: created.id, vote: 1);
      expect(upvoted.score, 1);
      expect(upvoted.userVote, 1);

      final downvoted =
          await repo.voteMessage(messageId: created.id, vote: -1);
      expect(downvoted.score, -1);
      expect(downvoted.userVote, -1);

      final clearedVote =
          await repo.voteMessage(messageId: created.id, vote: -1);
      expect(clearedVote.score, 0);
      expect(clearedVote.userVote, 0);

      // Admin status change & report
      final inReview = await repo.updateMessageStatus(
        messageId: created.id,
        status: PostStatuses.inReview,
      );
      expect(inReview.status, PostStatuses.inReview);

      final reported = await repo.reportMessage(created.id);
      expect(reported.isReported, isTrue);

      // Nested comment & reply
      final afterRoot = await repo.addComment(
        messageId: created.id,
        author: 'u/tester',
        authorId: 'user_tester',
        authorIsVerified: true,
        text: 'Root test comment',
      );
      expect(afterRoot.totalCommentCount, 1);

      final addedRootId = afterRoot.comments.first.id;
      final afterReply = await repo.addComment(
        messageId: created.id,
        author: 'u/replier',
        authorId: 'user_replier',
        text: 'Nested test reply',
        parentCommentId: addedRootId,
      );
      expect(afterReply.totalCommentCount, 2);

      // Verify persistence
      final reloaded = await LocalForumRepository().getMessages();
      expect(reloaded.length, 1);
      expect(reloaded.first.status, PostStatuses.inReview);
      expect(reloaded.first.isReported, isTrue);
      expect(reloaded.first.authorIsVerified, isTrue);
      expect(reloaded.first.attachment?.name, 'schedule.pdf');
      expect(reloaded.first.totalCommentCount, 2);
    });
  });

  group('Campus Voice widget tests', () {
    Future<void> signUpViaAppBar(
      WidgetTester tester, {
      required String username,
      required String email,
      String password = 'password123',
    }) async {
      await tester.tap(find.text('Sign In').first);
      await tester.pumpAndSettle();

      // Switch to Sign Up tab
      await tester.tap(find.text('Sign Up').first);
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), username);
      await tester.enterText(fields.at(1), email);
      await tester.enterText(fields.at(2), password);

      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      await tester.pumpAndSettle();
      await tester.tap(checkbox);
      await tester.pumpAndSettle();

      final submitBtn = find.widgetWithText(FilledButton, 'Sign Up');
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();
    }

    Future<void> signInViaAppBar(
      WidgetTester tester, {
      required String email,
      String password = 'password123',
    }) async {
      await tester.tap(find.text('Sign In').first);
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), email);
      await tester.enterText(fields.at(1), password);

      final submitBtn = find.widgetWithText(FilledButton, 'Sign In');
      await tester.ensureVisible(submitBtn);
      await tester.pumpAndSettle();
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();
    }

    Future<void> logOutViaSettings(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Log Out'), 200.0);
      await tester.ensureVisible(find.text('Log Out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();
    }

    testWidgets(
        'opens directly into feed, enforces read-only guest mode, supports AGÜ sign-up/in with username, and DB-driven admin actions',
        (WidgetTester tester) async {
      final authService = LocalAuthService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            forumRepositoryProvider.overrideWithValue(LocalForumRepository()),
            authServiceProvider.overrideWithValue(authService),
            postCooldownProvider.overrideWithValue(Duration.zero),
          ],
          child: const ForumApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Opens directly into Campus Voice feed (zero friction)
      expect(find.text('Campus Voice'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);

      // Guest cannot open AddMessageSheet -> sees sign-in SnackBar
      await tester.tap(find.byTooltip('Add Message'));
      await tester.pumpAndSettle();
      expect(
        find.text('Sign in with your @agu.edu.tr email to post, comment, or vote.'),
        findsOneWidget,
      );
      expect(find.byType(AddMessageSheet), findsNothing);

      // Sign up as Bob with Username + AGÜ email + Password
      await signUpViaAppBar(
        tester,
        username: 'bob',
        email: 'bob@ogr.agu.edu.tr',
      );

      // Bob creates a post in Library (Kütüphane) and sees Add Photo / Add Document buttons
      await tester.tap(find.byTooltip('Add Message'));
      await tester.pumpAndSettle();

      expect(find.text('Add Photo'), findsOneWidget);
      expect(find.text('Add Document'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AddMessageSheet),
          matching: find.text('Library'),
        ),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Campus Post');
      await tester.enterText(fields.at(1), 'Hello campus!');
      await tester.tap(find.text('Post Message'));
      await tester.pumpAndSettle();

      expect(find.text('Campus Post'), findsOneWidget);
      expect(find.text('u/bob'), findsOneWidget);
      expect(find.text('Open'), findsOneWidget);

      // Bob adds a comment so we can test guest vs verified comment liking
      await tester.tap(find.text('Campus Post'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Bob comment');
      await tester.tap(find.byTooltip('Send Comment'));
      await tester.pumpAndSettle();
      expect(find.text('Bob comment'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Log out -> guest can read Campus Post & comment, but cannot vote or like comments
      await logOutViaSettings(tester);
      expect(find.text('Campus Post'), findsOneWidget);
      await tester.tap(find.byTooltip('Upvote (+1)'));
      await tester.pumpAndSettle();
      expect(
        find.text('Sign in with your @agu.edu.tr email to post, comment, or vote.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Campus Post'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(CommentTreeTile),
          matching: find.byIcon(Icons.arrow_upward_outlined),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Sign in with your @agu.edu.tr email to post, comment, or vote.'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Sign up as Alice -> can upvote and report
      await signUpViaAppBar(
        tester,
        username: 'alice',
        email: 'alice@ogr.agu.edu.tr',
      );

      await tester.tap(find.byTooltip('Upvote (+1)'));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsWidgets);

      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsNothing);
      expect(find.text('Report Content'), findsOneWidget);
      await tester.tap(find.text('Report Content'));
      await tester.pumpAndSettle();
      expect(find.text('Reported'), findsOneWidget);

      // Log out and sign in as DB-assigned admin (isAdmin: true)
      await logOutViaSettings(tester);
      authService.nextUserIsAdmin = true;
      await signInViaAppBar(tester, email: 'admin@agu.edu.tr');

      // Admin changes status to Resolved
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      expect(find.text('Change Status'), findsOneWidget);
      await tester.tap(find.text('Change Status'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Resolved'));
      await tester.pumpAndSettle();
      expect(find.text('Resolved'), findsOneWidget);

      // Admin deletes the post
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Campus Post'), findsNothing);
    });

    testWidgets('enforces 10-second cooldown between posts',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            forumRepositoryProvider.overrideWithValue(LocalForumRepository()),
            authServiceProvider.overrideWithValue(
              LocalAuthService(
                presetUser: const ForumUser(
                  id: 'u1',
                  username: 'u/student',
                  isVerifiedAgu: true,
                ),
              ),
            ),
          ],
          child: const ForumApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Post #1 succeeds
      await tester.tap(find.byTooltip('Add Message'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'First');
      await tester.enterText(find.byType(TextFormField).at(1), 'Body 1');
      await tester.tap(find.text('Post Message'));
      await tester.pumpAndSettle();
      expect(find.text('First'), findsOneWidget);

      // Immediate Post #2 triggers cooldown warning
      await tester.tap(find.byTooltip('Add Message'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Second');
      await tester.enterText(find.byType(TextFormField).at(1), 'Body 2');
      await tester.tap(find.text('Post Message'));
      await tester.pumpAndSettle();

      expect(
        find.text('You are posting too fast, please wait a few seconds.'),
        findsOneWidget,
      );
    });
  });
}
