import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tort_house/data/location_service.dart';
import 'package:tort_house/state/app_providers.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('o‘zi turgan joy topiladi va manzil saqlanadi', (tester) async {
    final app = await pumpApp(
      tester,
      path: '/address',
      before: (container) =>
          container.read(branchProvider.notifier).select(branch('chortoq')),
    );
    expect(find.text('Navro‘z ko‘chasi 5, Chortoq'), findsOneWidget);
    expect(find.textContaining('Chortoq filialdan'), findsOneWidget);

    await tester.tap(find.text('Shu yerga yetkazilsin'));
    await settle(tester, 40);
    final saved = app.container.read(deliveryAddressProvider);
    expect(saved?.latitude, 41.0705);
    expect(saved?.label, 'Navro‘z ko‘chasi 5, Chortoq');
  });

  testWidgets('boshqa joy: karta suriladi yoki bosiladi', (tester) async {
    final app = await pumpApp(
      tester,
      path: '/address',
      before: (container) =>
          container.read(branchProvider.notifier).select(branch('chortoq')),
    );
    await tester.drag(find.byType(FlutterMap), const Offset(80, 120));
    await settle(tester);
    await tester.tap(find.text('Shu yerga yetkazilsin'));
    await settle(tester, 40);
    final dragged = app.container.read(deliveryAddressProvider)!;
    expect(dragged.latitude, greaterThan(41.0705));
    expect(dragged.longitude, lessThan(71.8190));

    app.router.go('/address?new=1');
    await settle(tester);
    await tester.tapAt(const Offset(300, 450));
    await settle(tester);
    await tester.tap(find.text('Shu yerga yetkazilsin'));
    await settle(tester, 40);
    final tapped = app.container.read(deliveryAddressProvider)!;
    expect(tapped.longitude, greaterThan(71.8190));
  });

  testWidgets('ruxsat berilmasa ham kartadan tanlasa bo‘ladi', (tester) async {
    final app = await pumpApp(
      tester,
      path: '/address',
      location: FakeLocation(
        result: const LocationResult.failed(LocationProblem.denied),
        label: null,
      ),
      before: (container) =>
          container.read(branchProvider.notifier).select(branch('uychi')),
    );
    expect(find.text(LocationProblem.denied.message), findsOneWidget);
    final confirm = find.ancestor(
      of: find.text('Shu yerga yetkazilsin'),
      matching: find.byType(FilledButton),
    );
    // Mijoz joyni tanlamaguncha filialning o‘zi manzil bo‘lib ketmaydi.
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tester.drag(find.byType(FlutterMap), const Offset(60, 60));
    await settle(tester);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    await tester.tap(confirm);
    await settle(tester, 40);
    expect(
      app.container.read(deliveryAddressProvider)?.label,
      'Kartada belgilangan joy',
    );
  });
}
