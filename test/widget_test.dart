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
        category: 'Kütüphane',
        title: 'First Post',
        content: 'Hello world',
      );
      expect(created.category, 'Kütüphane');
      expect(created.status, PostStatuses.open);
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
      expect(reloaded.first.totalCommentCount, 2);
    });
  });

  group('Campus Voice widget tests', () {
    testWidgets(
        'supports category creation, voting, reporting, admin status update & deletion',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            forumRepositoryProvider.overrideWithValue(LocalForumRepository()),
            authServiceProvider.overrideWithValue(LocalAuthService()),
          ],
          child: const ForumApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Login as guest
      expect(find.text('Campus Voice'), findsOneWidget);
      await tester.tap(find.text('Continue as Guest'));
      await tester.pumpAndSettle();

      // Create a post in Library (Kütüphane)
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

      // Upvote the post
      await tester.tap(find.byTooltip('Upvote (+1)'));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsWidgets);

      // Log out and log in as Alice to test reporting
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Log Out'), 200.0);
      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'alice');
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

      // Alice reports Guest's post via 3-dots menu
      await tester.tap(find.byIcon(Icons.more_vert).first);
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsNothing);
      expect(find.text('Report Content'), findsOneWidget);
      await tester.tap(find.text('Report Content'));
      await tester.pumpAndSettle();
      expect(find.text('Reported'), findsOneWidget);

      // Log out and log in as Admin via admin_agu code
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Log Out'), 200.0);
      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(1), kAdminCode);
      await tester.tap(find.text('Log In'));
      await tester.pumpAndSettle();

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
  });
}
