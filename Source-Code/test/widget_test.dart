import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:used_craft_track/app.dart';
import 'package:used_craft_track/services/local_auth_repository.dart';
import 'package:used_craft_track/services/prefs_craft_repository.dart';

void main() {
  testWidgets('Shows Welcome onboarding, Auth screen, then role cockpit',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final craftRepo = InMemoryCraftRepository(seedSamples: true);
    final authRepo = LocalAuthRepository(persist: false);

    await tester.pumpWidget(
      UsedCraftTrackApp(repository: craftRepo, authRepository: authRepo),
    );
    await tester.pumpAndSettle();

    // First launch shows Welcome & Vehicle Transfer onboarding
    expect(find.text('WELCOME'), findsOneWidget);
    expect(find.text('Explore transfer services'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    // Lands on Auth screen
    expect(find.text('SECURE STUDIO ACCESS'), findsOneWidget);
    expect(find.text('Continue with Phone OTP'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);

    // Quick-fill Admin demo & sign in
    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in').last);
    await tester.pumpAndSettle();

    expect(find.text('STUDIO TELEMETRY'), findsOneWidget);
    expect(find.text('ACTIVE TRANSFERS'), findsOneWidget);
    expect(find.text('PENDING DOCS'), findsOneWidget);
    expect(find.text('COMPLETED CASES'), findsOneWidget);
    expect(find.text('ALERTS'), findsWidgets);
    expect(find.text('QUICK ACTIONS'), findsOneWidget);
    expect(find.text('Users'), findsOneWidget);
  });
}
