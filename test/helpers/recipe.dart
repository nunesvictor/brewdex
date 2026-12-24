import 'dart:ui' show Tristate;

import 'package:brewdex/core/widgets/dial.dart';
import 'package:brewdex/core/widgets/number_sheet.dart';
import 'package:brewdex/features/shots/presentation/recipe_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// O mostrador da receita com o nome [label] (#142).
Finder dialOf(String label) =>
    find.byWidgetPredicate((w) => w is Dial && w.label == label);

/// A folha do número aberta (v1.0.1).
NumberSheet numberSheet(WidgetTester tester) =>
    tester.widget<NumberSheet>(find.byType(NumberSheet));

/// A régua da folha do número aberta.
NumberRuler ruler(WidgetTester tester) =>
    tester.widget<NumberRuler>(find.byType(NumberRuler));

/// A linha do cartão da receita com o nome [label].
Finder rowOf(String label) =>
    find.byWidgetPredicate((w) => w is RecipeRow && w.label == label);

/// O valor de [label] na receita: o do dial ou, sem dial, o da linha.
String recipeValue(WidgetTester tester, String label) {
  final dial = dialOf(label);
  if (dial.evaluate().isNotEmpty) return tester.widget<Dial>(dial.first).value;
  return tester.widget<RecipeRow>(rowOf(label)).value;
}

/// Abre "Mais detalhes", se estiver fechado.
Future<void> openMoreDetails(WidgetTester tester) async {
  if (find.text(ptText.shotNotesLabel).evaluate().isNotEmpty) return;
  final more = find.text(ptText.shotMoreDetails);
  await tester.ensureVisible(more);
  await tester.pumpAndSettle();
  await tester.tap(more);
  await tester.pumpAndSettle();
}

/// Passa a nova para "sem cronômetro" (#143), se ela estiver cronometrada:
/// o tempo vira um dial, e o botão grande, o Salvar.
Future<void> untimed(WidgetTester tester) async {
  final button = find.text(ptText.shotSaveUntimed);
  if (button.evaluate().isEmpty) return;
  await tester.tap(button);
  await tester.pumpAndSettle();
}

/// Salva sem cronômetro: o Salvar do formulário.
Future<void> saveUntimed(WidgetTester tester) async {
  await untimed(tester);
  await tester.tap(find.text(ptText.actionSave));
  await tester.pumpAndSettle();
}

/// Abre o ajuste grande de [label]: pela linha da receita ou pelo dial. O
/// tempo só tem dial sem cronômetro: se não houver, passa para ele.
Future<void> openDial(WidgetTester tester, String label) async {
  if (rowOf(label).evaluate().isEmpty && dialOf(label).evaluate().isEmpty) {
    await untimed(tester);
  }
  // Um campo com foco puxa a rolagem de volta para ele.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  final target = rowOf(label).evaluate().isNotEmpty
      ? rowOf(label)
      : dialOf(label);
  await tester.ensureVisible(target.first);
  await tester.pumpAndSettle();
  await tester.tap(target.first);
  await tester.pumpAndSettle();
}

/// Digita [text] em [label] pelo ajuste grande e fecha com "Pronto".
Future<void> setRecipe(WidgetTester tester, String label, String text) async {
  await openDial(tester, label);
  await tester.enterText(
    find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    ),
    text,
  );
  await tester.pump();
  await tester.tap(find.text(ptText.actionDone));
  await tester.pumpAndSettle();
}

/// Anda [steps] passos (negativo, para trás) na régua de [label] e fecha
/// com "Pronto".
Future<void> turnDial(WidgetTester tester, String label, int steps) async {
  await openDial(tester, label);
  for (var i = 0; i < steps.abs(); i++) {
    ruler(tester).onStep!(steps.sign);
    await tester.pump();
  }
  await tester.tap(find.text(ptText.actionDone));
  await tester.pumpAndSettle();
}

/// Rola até [finder] e toca.
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

/// A escolha com o texto [label] (as cestas, as bebidas) está marcada.
bool isChosen(WidgetTester tester, String label) =>
    tester.getSemantics(find.text(label)).flagsCollection.isSelected ==
    Tristate.isTrue;
