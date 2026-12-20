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
      );
      expect(created.category, 'Kütüphane');
      expect(created.status, PostStatuses.open);
      expect(created.authorIsVerified, isTrue);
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
      expect(reloaded.first.totalCommentCount, 2);
    });
  });

  group('Campus Voice widget tests', () {
    Future<void> acceptRules(WidgetTester tester) async {
      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      await tester.pumpAndSettle();
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
    }

    Future<void> signInDemo(WidgetTester tester) async {
      await acceptRules(tester);
      final demoBtn = find.text('Continue as Anonymous / Demo');
      await tester.ensureVisible(demoBtn);
      await tester.pumpAndSettle();
      await tester.tap(demoBtn);
      await tester.pumpAndSettle();
    }

    Future<void> signInVerifiedAgu(
      WidgetTester tester, {
      required String nickname,
      required String email,
    }) async {
      await acceptRules(tester);
      final nickField = find.byType(TextField).first;
      await tester.ensureVisible(nickField);
      await tester.pumpAndSettle();
      await tester.enterText(nickField, nickname);

      final emailField = find.byType(TextField).at(1);
      await tester.ensureVisible(emailField);
      await tester.pumpAndSettle();
      await tester.enterText(emailField, email);

      final sendBtn = find.text('Send Verification Link / Code');
      await tester.ensureVisible(sendBtn);
      await tester.pumpAndSettle();
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      final otpField = find.byType(TextField).at(2);
      await tester.ensureVisible(otpField);
      await tester.pumpAndSettle();
      await tester.enterText(otpField, '123456');

      final verifyBtn = find.text('Verify & Sign In');
      await tester.ensureVisible(verifyBtn);
      await tester.pumpAndSettle();
      await tester.tap(verifyBtn);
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
        'enforces rules checkbox, demo vote gate, verified voting/reporting, and DB-driven admin actions',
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

      // Login screen shows Campus Voice, read-only subtitle, and no Admin Code field
      expect(find.text('Campus Voice'), findsOneWidget);
      expect(
        find.text(
          'Read-only preview mode (@agu.edu.tr required to post or vote)',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Admin Code'), findsNothing);

      // Sign in via Quick Anonymous / Demo (read-only)
      await signInDemo(tester);

      // Demo user cannot open AddMessageSheet -> sees verification SnackBar
      await tester.tap(find.byTooltip('Add Message'));
      await tester.pumpAndSettle();
      expect(
        find.text('Verify your @agu.edu.tr email to post, comment, or vote.'),
        findsOneWidget,
      );
      expect(find.byType(AddMessageSheet), findsNothing);

      // Log out via Settings and sign in as Verified AGÜ user (Bob)
      await logOutViaSettings(tester);
      await signInVerifiedAgu(
        tester,
        nickname: 'bob',
        email: 'bob@ogr.agu.edu.tr',
      );

      // Verified AGÜ user creates a post in Library (Kütüphane)
      await tester.tap(find.byTooltip('Add Message'));
      await tester.pumpAndSettle();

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
      expect(find.text('Open'), findsOneWidget);

      // Log out and sign in as Demo user to confirm read-only access on existing post
      await logOutViaSettings(tester);
      await signInDemo(tester);

      // Demo user sees the post, but voting shows verification SnackBar
      expect(find.text('Campus Post'), findsOneWidget);
      await tester.tap(find.byTooltip('Upvote (+1)'));
      await tester.pumpAndSettle();
      expect(
        find.text('Verify your @agu.edu.tr email to post, comment, or vote.'),
        findsOneWidget,
      );

      // Log out and sign in as Verified AGÜ student (Alice) via OTP
      await logOutViaSettings(tester);
      await signInVerifiedAgu(
        tester,
        nickname: 'alice',
        email: 'alice@ogr.agu.edu.tr',
      );

      // Verified AGÜ user can upvote and report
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

      // Log out and sign in with DB-assigned admin role (isAdmin: true)
      await logOutViaSettings(tester);
      authService.nextUserIsAdmin = true;
      await signInDemo(tester);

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
