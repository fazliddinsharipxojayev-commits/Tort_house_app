import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tort_house/data/local_store.dart';
import 'package:tort_house/data/location_service.dart';
import 'package:tort_house/state/app_providers.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadAppFonts);
  const title = 'Qaysi filialdan buyurtma qilasiz?';

  testWidgets('the first launch asks for a branch and remembers it', (
    tester,
  ) async {
    final store = MemoryStore();
    final app = await pumpApp(tester, branch: null, store: store);
    expect(find.text(title), findsOneWidget);
    expect(find.text('Menyu'), findsNothing);

    await tester.tap(find.text('Uychi filial'));
    await settle(tester);
    expect(app.container.read(branchProvider)?.id, 'uychi');
    expect(find.text(title), findsNothing);
    expect(find.text('Menyu'), findsWidgets);
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);

    await pumpApp(tester, branch: null, store: store);
    expect(find.text(title), findsNothing);
  });

  testWidgets('the nearest branch comes first', (tester) async {
    await pumpApp(
      tester,
      branch: null,
      location: FakeLocation(
        result: const LocationResult.found(41.1137, 72.0797),
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Menga eng yaqinini topish'),
      80,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Menga eng yaqinini topish'));
    await settle(tester);
    expect(find.textContaining('Sizga eng yaqini'), findsOneWidget);
  });

  testWidgets('without location the list still works', (tester) async {
    await pumpApp(
      tester,
      branch: null,
      location: FakeLocation(
        result: const LocationResult.failed(LocationProblem.denied),
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Menga eng yaqinini topish'),
      80,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Menga eng yaqinini topish'));
    await settle(tester);
    expect(find.textContaining('Joylashuv aniqlanmadi'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(find.text(title), findsOneWidget);
  });

  testWidgets('the branch screen fits a small phone with large text', (
    tester,
  ) async {
    await pumpApp(
      tester,
      branch: null,
      size: const Size(320, 568),
      textScale: 1.4,
    );
    expect(find.text(title), findsOneWidget);
  });
}
