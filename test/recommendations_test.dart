import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:modiin4u/features/community/models/post.dart';
import 'package:modiin4u/features/community/providers/post_providers.dart';
import 'package:modiin4u/features/community/screens/community_screen.dart';
import 'package:modiin4u/features/community/screens/recommend_screen.dart';
import 'package:modiin4u/features/community/screens/saved_posts_screen.dart';
import 'package:modiin4u/features/community/widgets/weekly_recommendations.dart';
import 'package:modiin4u/features/auth/models/user_model.dart';
import 'package:modiin4u/features/auth/providers/auth_provider.dart';
import 'package:modiin4u/l10n/app_localizations.dart';
import 'package:modiin4u/shared/widgets/shell_scaffold.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'offline_supabase.dart';

class _StubAuth extends StateNotifier<UserModel?> implements AuthNotifier {
  _StubAuth(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A phone, in Hebrew, with [home] as the only page.
Future<void> _pump(WidgetTester tester, Widget home, List<Override> overrides) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(routes: [GoRoute(path: '/', builder: (_, _) => home)]);
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('he'),
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(setUpOfflineSupabase);

  test('the database’s refusals are told apart', () {
    String say(String message) => postErrorMessage(PostgrestException(message: message), he: false);
    expect(say('daily-limit'), contains('3 recommendations'));
    expect(say('place-limit'), contains('90 days'));
    expect(say('place-required'), contains('Choose the place'));
    expect(say('terms-not-accepted'), contains('terms'));
    expect(say('name-not-allowed'), contains('not allowed'));
    expect(say('anything else'), contains('try again'));
  });

  test('the + button is on the four main screens only', () {
    for (final path in ['/', '/news', '/news/category/1', '/businesses', '/community']) {
      expect(ShellScaffold.hasRecommendButton(path), isTrue, reason: path);
    }
    for (final path in ['/me', '/map', '/municipal', '/realestate']) {
      expect(ShellScaffold.hasRecommendButton(path), isFalse, reason: path);
    }
  });

  test('a removed place leaves no name and no link', () {
    final post = Post.fromJson({'id': '1', 'body': 'x', 'business_id': 'b', 'businesses': null, 'photos': <String>[]});
    expect(post.placeName, isNull);
    expect(post.placeRoute, isNull);
  });

  testWidgets('the feed shows a recommendation and marks a waiting one', (tester) async {
    await _pump(tester, const CommunityScreen(), [
      authProvider.overrideWith((ref) => _StubAuth(null)),
      feedPostsProvider.overrideWith(
        (ref) async => const [
          Post(
            id: '1',
            authorId: 'a',
            authorName: 'Dana',
            businessId: 'b',
            businessName: 'Test place',
            body: 'A long enough recommendation that runs on and on. ',
            photos: [''],
            status: 'pending',
          ),
        ],
      ),
    ]);
    expect(find.text('Test place'), findsOneWidget);
    expect(find.text('ממתין לאישור'), findsOneWidget);
    expect(find.text('כל הקטגוריות'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the form asks for the terms and for what is missing', (tester) async {
    await _pump(tester, const RecommendScreen(), [
      authProvider.overrideWith(
        (ref) => _StubAuth(UserModel(id: 'u', name: 'Test', phone: '', createdAt: DateTime(2026))),
      ),
      needsUgcTermsProvider.overrideWith((ref) async => true),
    ]);
    await tester.pump();
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('אני מאשר/ת את תנאי השימוש'), findsOneWidget);
    await tester.tap(find.text('פרסום'));
    await tester.pump();
    expect(find.text('יש להוסיף לפחות תמונה אחת.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the menu reads Home to Me from the right, and + sits bottom left', (tester) async {
    await _pump(
      tester,
      const ShellScaffold(child: SizedBox.expand()),
      [authProvider.overrideWith((ref) => _StubAuth(null))],
    );
    final xs = [for (final label in ['בית', 'חדשות', 'קהילה', 'עסקים', 'אני']) tester.getCenter(find.text(label)).dx];
    expect(xs, orderedEquals([...xs]..sort((a, b) => b.compareTo(a))));
    final button = tester.getRect(find.byType(FloatingActionButton));
    expect(button.left, 16);
    expect(button.bottom, lessThan(tester.getTopLeft(find.text('בית')).dy));
  });

  testWidgets('no recommendations this week, no strip', (tester) async {
    await _pump(tester, const Material(child: WeeklyRecommendations()), [
      weeklyPostsProvider.overrideWith((ref) async => const []),
    ]);
    expect(find.text('מומלצים השבוע'), findsNothing);
  });

  testWidgets('nothing saved is said', (tester) async {
    await _pump(tester, const SavedPostsScreen(), [
      authProvider.overrideWith((ref) => _StubAuth(null)),
      savedPostsProvider.overrideWith((ref) async => const []),
    ]);
    expect(find.textContaining('עדיין לא שמרתם'), findsOneWidget);
  });
}
