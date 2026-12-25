import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:racerunner/main.dart';
import 'package:racerunner/screens/welcome_screen.dart';
import 'package:racerunner/screens/auth_screen.dart';

void main() {
  testWidgets('RaceRunner welcome and authentication flow', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(const RaceRunnerApp());
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Sign In'));
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.tap(find.byTooltip('Back to welcome'));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomeScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Create Account'));
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
  });
}
