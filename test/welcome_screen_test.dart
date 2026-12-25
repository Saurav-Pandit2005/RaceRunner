import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:racerunner/screens/welcome_screen.dart';

void main() {
  testWidgets('welcome offers sign in, registration and guest access', (
    tester,
  ) async {
    final actions = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: WelcomeScreen(
          onSignIn: () => actions.add('signIn'),
          onRegister: () => actions.add('register'),
          onGuest: () => actions.add('guest'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final label in ['Create Account', 'Sign In', 'Continue as Guest']) {
      final button = find.text(label);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }
    expect(actions, ['register', 'signIn', 'guest']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('small phone can scroll to guest access', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var entered = false;
    await tester.pumpWidget(
      MaterialApp(
        home: WelcomeScreen(
          onSignIn: () {},
          onRegister: () {},
          onGuest: () => entered = true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final guest = find.text('Continue as Guest');
    await tester.ensureVisible(guest);
    await tester.pumpAndSettle();
    await tester.tap(guest);
    expect(entered, isTrue);
    expect(tester.takeException(), isNull);
  });
}
