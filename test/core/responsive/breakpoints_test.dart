import 'package:brewdex/core/responsive/breakpoints.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/helpers.dart';

void main() {
  test('classifica a largura da janela', () {
    expect(WindowSize.fromWidth(400), WindowSize.compact);
    // iPad em retrato: ainda o layout do celular.
    expect(WindowSize.fromWidth(834), WindowSize.compact);
    expect(WindowSize.fromWidth(WindowSize.mediumMin), WindowSize.medium);
    expect(WindowSize.fromWidth(WindowSize.expandedMin), WindowSize.expanded);

    expect(WindowSize.compact.isCompact, isTrue);
    expect(WindowSize.medium.isCompact, isFalse);
    expect(WindowSize.medium.isExpanded, isFalse);
    expect(WindowSize.expanded.isExpanded, isTrue);
  });

  testWidgets('lê a largura da tela', (tester) async {
    late WindowSize size;
    await pumpWidgetApp(
      tester,
      Builder(
        builder: (context) {
          size = WindowSize.of(context);
          return const SizedBox();
        },
      ),
      size: expandedSize,
    );

    expect(size, WindowSize.expanded);
  });
}
