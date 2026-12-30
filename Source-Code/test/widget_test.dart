import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:used_craft_track/app.dart';
import 'package:used_craft_track/services/prefs_craft_repository.dart';

void main() {
  testWidgets('Used Craft Track app shell renders dashboard and navigation',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final repo = InMemoryCraftRepository(seedSamples: true);

    await tester.pumpWidget(UsedCraftTrackApp(repository: repo));
    await tester.pumpAndSettle();

    expect(find.text('Used Craft Track'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Inventory'), findsOneWidget);
    expect(find.text('Projects'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
    expect(find.text('OFFLINE STUDIO STASH'), findsOneWidget);

    await tester.tap(find.text('Inventory'));
    await tester.pumpAndSettle();
    expect(find.text('Indigo Denim Scraps'), findsOneWidget);

    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();
    expect(find.text('Patchwork Denim Tote'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Activity ledger'), findsOneWidget);
  });
}
