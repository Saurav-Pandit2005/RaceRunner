import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:racerunner/screens/welcome_screen.dart';

const _labels = ['Create Account', 'Sign In', 'Continue as Guest'];

Future<void> _showWelcome(
  WidgetTester tester,
  Size size,
  List<String> actions, {
  double textScale = 1,
  EdgeInsets safePadding = const EdgeInsets.only(top: 24, bottom: 24),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: safePadding,
          viewPadding: safePadding,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: WelcomeScreen(
        onSignIn: () => actions.add('signIn'),
        onRegister: () => actions.add('register'),
        onGuest: () => actions.add('guest'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const sizes = [
    Size(320, 568),
    Size(360, 640),
    Size(360, 780),
    Size(393, 851),
    Size(430, 932),
    Size(768, 1024),
  ];

  for (final size in sizes) {
    testWidgets(
      'all actions visible without scrolling at ${size.width}x${size.height}',
      (tester) async {
        final actions = <String>[];
        await _showWelcome(tester, size, actions);

        final brand = tester.getRect(
          find.byKey(const ValueKey('welcome-brand')),
        );
        final hero = tester.getRect(find.byKey(const ValueKey('welcome-hero')));
        final artwork = tester.getRect(
          find.byKey(const ValueKey('welcome-artwork')),
        );
        // The image starts at the safe-area top. The logo is contained
        // in the photo's upper-left corner; it no longer takes its own row.
        expect(hero.top, closeTo(24, .5));
        expect(artwork.top, closeTo(hero.top, .5));
        expect(brand.top, greaterThanOrEqualTo(artwork.top));
        expect(brand.top - artwork.top, lessThanOrEqualTo(12.5));
        expect(brand.bottom, lessThanOrEqualTo(artwork.bottom));
        expect(brand.left, greaterThanOrEqualTo(artwork.left));
        expect(brand.right, lessThan(artwork.center.dx));
        expect(brand.width, greaterThan(0));
        expect(find.text('RaceRunner', findRichText: true), findsNothing);
        expect(hero.height, greaterThan(0));

        final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
        expect(scroll.position.maxScrollExtent, lessThanOrEqualTo(.5));

        for (final label in _labels) {
          final button = find.text(label);
          expect(button.hitTestable(), findsOneWidget);
          final rect = tester.getRect(button);
          expect(rect.top, greaterThanOrEqualTo(24));
          expect(rect.bottom, lessThanOrEqualTo(size.height - 24));
          await tester.tap(button);
          await tester.pumpAndSettle();
        }
        expect(actions, ['register', 'signIn', 'guest']);
        expect(tester.takeException(), isNull);
      },
    );
  }

  // Match the reported failure size as well as a compact phone. The
  // seamless artwork must reach both edges even when the runner photo
  // itself has to be narrower than the viewport.
  for (final size in [const Size(393, 960), const Size(320, 568)]) {
    testWidgets(
      'full-width artwork with proportional runner at ${size.width}x${size.height}',
      (tester) async {
        await _showWelcome(tester, size, <String>[]);
        final hero = tester.getRect(find.byKey(const ValueKey('welcome-hero')));
        final artwork = tester.getRect(
          find.byKey(const ValueKey('welcome-artwork')),
        );
        final photo = tester.getRect(
          find.byKey(const ValueKey('welcome-runner-photo')),
        );
        expect(artwork.left, closeTo(hero.left, .5));
        expect(artwork.right, closeTo(hero.right, .5));
        expect(artwork.top, closeTo(hero.top, .5));
        expect(photo.center.dx, closeTo(hero.center.dx, .5));
        expect(photo.height, greaterThan(0));
        expect(photo.width / photo.height, inInclusiveRange(.749, .901));

        if (photo.width < artwork.width - .5) {
          final left = tester.getRect(
            find.byKey(const ValueKey('welcome-left-edge')),
          );
          final right = tester.getRect(
            find.byKey(const ValueKey('welcome-right-edge')),
          );
          expect(left.left, closeTo(artwork.left, .5));
          expect(left.right, closeTo(photo.left, .5));
          expect(right.left, closeTo(photo.right, .5));
          expect(right.right, closeTo(artwork.right, .5));
        }

        expect(find.text('Continue as Guest').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('increased text size on a regular phone keeps guest visible', (
    tester,
  ) async {
    final actions = <String>[];
    await _showWelcome(tester, const Size(360, 640), actions, textScale: 1.3);
    final guest = find.text('Continue as Guest');
    expect(guest.hitTestable(), findsOneWidget);
    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position
          .maxScrollExtent,
      lessThanOrEqualTo(.5),
    );
    await tester.tap(guest);
    expect(actions, ['guest']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'portrait actions remain reachable even in a very short viewport',
    (tester) async {
      final actions = <String>[];
      await _showWelcome(tester, const Size(320, 480), actions, textScale: 1.5);
      final footer = tester.getRect(
        find.byKey(const ValueKey('welcome-actions')),
      );
      expect(footer.bottom, lessThanOrEqualTo(456));
      for (final label in _labels) {
        final button = find.text(label);
        expect(button.hitTestable(), findsOneWidget);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
      expect(actions, ['register', 'signIn', 'guest']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('large text can scroll to all actions without overlap', (
    tester,
  ) async {
    final actions = <String>[];
    await _showWelcome(tester, const Size(320, 568), actions, textScale: 2);
    for (final label in _labels) {
      final button = find.text(label);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }
    expect(actions, ['register', 'signIn', 'guest']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('short landscape window keeps guest access reachable', (
    tester,
  ) async {
    final actions = <String>[];
    await _showWelcome(tester, const Size(640, 320), actions);

    final guest = find.text('Continue as Guest');
    await tester.ensureVisible(guest);
    await tester.pumpAndSettle();
    expect(guest.hitTestable(), findsOneWidget);
    await tester.tap(guest);
    expect(actions, ['guest']);
    expect(tester.takeException(), isNull);
  });
}
