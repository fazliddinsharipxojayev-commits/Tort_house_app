import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tort_house/data/models/bakery_models.dart';
import 'package:tort_house/data/repositories/mock_repository.dart';
import 'package:tort_house/widgets/chip_slider.dart';

void main() {
  testWidgets(
    'chip indicator tracks the selected chip through horizontal scroll',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);

      var selectedId = 'tort';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => ChipSlider(
                categories: MockRepository.categories,
                selectedId: selectedId,
                onSelected: (id) => setState(() => selectedId = id),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final indicator = find.byKey(
        const ValueKey('chip-selection-indicator-surface'),
      );
      final selectedTort = find.byKey(const ValueKey('chip-background-tort'));
      expect(tester.getRect(indicator), tester.getRect(selectedTort));

      await tester.tap(find.text('Tortlar'));
      await tester.pumpAndSettle();

      final selectedChip = find.byKey(const ValueKey('chip-background-tort'));
      final indicatorRect = tester.getRect(indicator);
      final selectedRect = tester.getRect(selectedChip);
      expect(indicatorRect.left, closeTo(selectedRect.left, 0.5));
      expect(indicatorRect.width, closeTo(selectedRect.width, 0.5));
      expect(indicatorRect.height, closeTo(selectedRect.height, 0.5));
    },
  );

  test('premium and celebration categories lead the chip order', () {
    final categories = [
      const Category(id: 'other', name: 'Shirinliklar', imageKey: ''),
      const Category(id: 'bayram', name: 'Bayramona', imageKey: ''),
      const Category(id: 'premium', name: 'Premium tortlar', imageKey: ''),
    ];
    expect(orderHomeCategories(categories).map((category) => category.id), [
      'premium',
      'bayram',
      'other',
    ]);
  });
}
