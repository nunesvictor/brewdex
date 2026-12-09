import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:brewdex/features/tasting/presentation/flavor_picker.dart';
import 'package:brewdex/features/tasting/presentation/flavor_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

/// O botão do nível [label] na linha do atributo [attribute].
Finder level(String attribute, String label) => find.descendant(
  of: find.ancestor(of: find.text(attribute), matching: find.byType(Row)).first,
  matching: find.text(label),
);

void main() {
  testWidgets('marca a degustação, escolhe sabores e salva (#76, #88)', (
    tester,
  ) async {
    final store = storeWith(shotsData());
    // s2 ainda não foi avaliada: a avaliação tem a tela dela (#88).
    await pumpFullApp(
      tester,
      store: store,
      location: Routes.tasteShot('b1', 's2'),
      overrides: [clockProvider.overrideWithValue(() => today)],
    );

    expect(
      find.textContaining(ptText.tastingTitle, findRichText: true),
      findsOneWidget,
    );
    await tap(tester, level(ptText.tasteAcidity, ptText.tasteLevelHigh));
    await tap(tester, level(ptText.tasteBody, ptText.tasteBodyMedium));
    // Tocar de novo tira a escolha.
    await tap(tester, level(ptText.tasteSweetness, ptText.tasteLevelLow));
    await tap(tester, level(ptText.tasteSweetness, ptText.tasteLevelLow));

    // A roda: os grupos primeiro; tocar num grupo abre os sabores.
    await tap(tester, find.text(ptText.flavorsChoose));
    expect(find.text(ptText.flavorGroupFruity), findsOneWidget);
    await tap(tester, find.text(ptText.flavorGroupFruity));
    await tap(tester, find.text(ptText.flavorCitrus));
    await tap(tester, find.text(ptText.flavorBerry));
    expect(find.text(ptText.flavorsChosen(2)), findsOneWidget);
    await tap(tester, find.text(ptText.flavorGroupChocolate));
    await tap(tester, find.text(ptText.flavorCocoa));
    await tap(tester, find.text(ptText.flavorsDone));
    // Tira o cacau pelo ✕.
    await tap(tester, find.byTooltip(ptText.flavorRemove(ptText.flavorCocoa)));

    await tap(tester, find.text(ptText.actionSave));
    final shot = shotById(savedData(store), 's2')!;
    expect(shot.flavors, ['berry', 'citrus']);
    expect(shot.acidity, TasteLevel.high);
    expect(shot.sweetness, isNull);
    expect(shot.body, TasteLevel.medium);
    // Na lista do grão e na referência (s2 é a referência do b1).
    expect(find.text('Frutas vermelhas · Cítrico'), findsNWidgets(2));
    // No cartão, só o que foge do médio (#87).
    expect(find.text('Muita acidez'), findsOneWidget);
    expect(find.text('Muita acidez · Corpo médio'), findsNothing);
    expect(tasteLine(ptText, shot), 'Muita acidez · Corpo médio');
  });

  testWidgets('desistir da roda não muda nada; um id novo não se perde', (
    tester,
  ) async {
    List<String>? picked = ['durian', 'cocoa'];
    await pumpWidgetApp(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Column(
            children: [
              TextButton(
                onPressed: () async =>
                    picked = await pickFlavors(context, picked!),
                child: const Text('abrir'),
              ),
            ],
          ),
        ),
      ),
    );

    await tap(tester, find.text('abrir'));
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(picked, isNull);

    picked = ['durian', 'cocoa'];
    await tap(tester, find.text('abrir'));
    await tap(tester, find.text(ptText.flavorGroupSweet));
    await tap(tester, find.text(ptText.flavorHoney));
    // Desmarca o cacau, que já vinha escolhido.
    await tap(tester, find.text(ptText.flavorGroupChocolate));
    await tap(tester, find.text(ptText.flavorCocoa));
    await tap(tester, find.text(ptText.flavorsDone));
    expect(picked, ['honey', 'durian']);
  });

  testWidgets('a referência mostra os sabores; em inglês e tela larga', (
    tester,
  ) async {
    final base = shotsData();
    final data = base.copyWith(
      shots: [
        for (final s in base.shots)
          if (s.id == 's2') s.copyWith(flavors: ['caramel']) else s,
      ],
    );
    await pumpFullApp(
      tester,
      store: storeWith(data),
      location: Routes.bean('b1'),
      locales: const [english],
      size: expandedSize,
      overrides: [clockProvider.overrideWithValue(() => today)],
    );

    // Na referência, na extração e no "O que você sentiu" do grão (#77).
    expect(find.text(enText.flavorCaramel), findsNWidgets(3));
    expect(find.text(enText.tastedTitle), findsOneWidget);
  });

  test('os textos de cada atributo e nível', () {
    final shot = Shot(
      id: 's',
      beanId: 'b',
      doseGrams: 1,
      yieldGrams: 2,
      createdAt: DateTime.utc(2026),
    );
    expect(tasteLine(ptText, shot), '');
    for (final l10n in [ptText, enText]) {
      for (final attribute in TasteAttribute.values) {
        expect(tasteAttributeLabel(l10n, attribute), isNotEmpty);
        for (final level in TasteLevel.values) {
          expect(tasteLevelLabel(l10n, attribute, level), isNotEmpty);
          expect(tastePhrase(l10n, attribute, level), isNotEmpty);
        }
      }
    }
    expect(
      tasteLine(
        enText,
        shot.copyWith(
          acidity: TasteLevel.low,
          sweetness: TasteLevel.high,
          bitterness: TasteLevel.medium,
          body: TasteLevel.high,
        ),
      ),
      'Low acidity · High sweetness · Medium bitterness · Full body',
    );
    expect(
      tasteLevelLabel(ptText, TasteAttribute.bitterness, TasteLevel.high),
      'Muito',
    );
    expect(
      tasteLevelLabel(ptText, TasteAttribute.body, TasteLevel.low),
      'Leve',
    );
    expect(flavorsLine(ptText, ['durian']), '');
    expect(beanById(shotsData(), 'b1'), isNotNull);
  });
}
