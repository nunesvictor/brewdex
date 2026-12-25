import 'package:brewdex/core/responsive/floating_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a posição ao lado da barra é a mesma a cada desenho', (
    tester,
  ) async {
    // Igual de um desenho para o outro: o Scaffold só anima o botão quando
    // a posição muda de verdade.
    final locations = <FloatingActionButtonLocation>[];
    final expanded = ValueNotifier(true);
    addTearDown(expanded.dispose);
    for (var i = 0; i < 2; i++) {
      await tester.pumpWidget(
        BarScope(
          expanded: expanded,
          child: Builder(
            builder: (context) {
              locations.add(barActionLocation(context));
              return const SizedBox();
            },
          ),
        ),
      );
    }

    expect(locations.first, locations.last);
    expect(locations.first.hashCode, locations.last.hashCode);
    expect(locations.first, isNot(FloatingActionButtonLocation.endFloat));
  });
}
