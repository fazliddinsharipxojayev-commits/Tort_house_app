import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tort_house/data/repositories/mock_repository.dart';
import 'package:tort_house/state/app_providers.dart';
import 'package:tort_house/widgets/bottom_sheet_host.dart';
import 'package:tort_house/widgets/cart_actions.dart';

void main() {
  testWidgets('adding without a branch gates, then adds after selection', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: TextButton(
                onPressed: () => addProductToCart(context, ref, 'p1'),
                child: const Text('Add product'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Add product'));
    await tester.pumpAndSettle();
    expect(find.text('Birinchi filialimizni tanlang'), findsOneWidget);
    expect(container.read(cartProvider), isEmpty);

    await tester.tap(find.text('Chortoq filial'));
    await tester.pumpAndSettle();
    expect(container.read(branchProvider)?.id, 'chortoq');
    expect(container.read(cartProvider), {'p1': 1});
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pumpAndSettle();
  });

  testWidgets('confirming a branch change clears the old cart', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(branchProvider.notifier).select(MockRepository.branches[0]);
    container.read(cartProvider.notifier).add('p1');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: TextButton(
                onPressed: () => showBranchPicker(context, ref),
                child: const Text('Change branch'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Change branch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Uychi filial'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Agar filialni hozir almashtirsangiz savatdagi tanlanganlar olib tashlanadi',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Tanlash'));
    await tester.pumpAndSettle();
    expect(container.read(branchProvider)?.id, 'uychi');
    expect(container.read(cartProvider), isEmpty);
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pumpAndSettle();
  });
}
