import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/presentation/pack_notes_card.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

/// O Mantiqueira (b1) com notas do pacote e sabores nas extrações.
BrewData tasted({List<String> packNotes = const []}) {
  final base = shotsData();
  return base.copyWith(
    beans: [
      for (final b in base.beans)
        if (b.id == 'b1') b.copyWith(packNotes: packNotes) else b,
    ],
    shots: [
      for (final s in base.shots)
        switch (s.id) {
          's1' => s.copyWith(flavors: ['caramel', 'citrus']),
          's2' => s.copyWith(flavors: ['milkChocolate', 'caramel']),
          _ => s,
        },
    ],
  );
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  test('o que já foi sentido: todas as extrações, na ordem da roda', () {
    final data = tasted();
    expect(
      tastedFlavors(data, beanById(data, 'b1')!),
      [Flavor.caramel, Flavor.milkChocolate, Flavor.citrus].toList()
        ..sort((a, b) => a.index.compareTo(b.index)),
    );
    expect(tastedFlavors(data, beanById(data, 'b2')!), isEmpty);
  });

  testWidgets('o detalhe: o pacote, as sentidas e as outras (#77)', (
    tester,
  ) async {
    await pumpFullApp(
      tester,
      store: storeWith(
        tasted(packNotes: ['milkChocolate', 'caramel', 'berry']),
      ),
      location: Routes.bean('b1'),
      overrides: [clockProvider.overrideWithValue(() => today)],
    );

    expect(find.byType(PackNotesCard), findsOneWidget);
    expect(find.text(ptText.packNotesMatched(2, 3)), findsOneWidget);
    expect(find.text(ptText.tastedAlso), findsOneWidget);
    // ✓ nas duas sentidas.
    expect(
      find.descendant(
        of: find.byType(PackNotesCard),
        matching: find.byIcon(Icons.check),
      ),
      findsNWidgets(2),
    );
  });

  testWidgets('sem nada sentido nem notas, sem o quadro', (tester) async {
    await pumpFullApp(
      tester,
      store: storeWith(shotsData()),
      location: Routes.bean('b2'),
      overrides: [clockProvider.overrideWithValue(() => today)],
    );

    expect(find.byType(PackNotesCard), findsNothing);
  });

  testWidgets('o cadastro guarda as notas do pacote; em inglês', (
    tester,
  ) async {
    final store = storeWith(shotsData());
    await pumpFullApp(
      tester,
      store: store,
      location: Routes.editBean('b2'),
      locales: const [english],
      overrides: [clockProvider.overrideWithValue(() => today)],
    );

    expect(find.text(enText.packNotesHint), findsOneWidget);
    await tap(tester, find.text(enText.packNotesChoose));
    await tap(tester, find.text(enText.flavorDarkChocolate));
    await tap(tester, find.text(enText.flavorHoney));
    await tap(tester, find.text(enText.flavorsDone));
    // Tira o mel pelo ✕.
    await tap(tester, find.byTooltip(enText.flavorRemove(enText.flavorHoney)));
    await tap(tester, find.text(enText.actionSave));

    expect(beanById(savedData(store), 'b2')!.packNotes, ['darkChocolate']);
    expect(find.text(enText.packNotesMatched(0, 1)), findsOneWidget);
  });
}
