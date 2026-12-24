import 'dart:math' as math;

import 'package:brewdex/core/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';

/// O carimbo (#143): um selo redondo, inclinado, com o texto em caixa alta,
/// como o de uma cafeteria. Diz como ficou ("no alvo", "rápido").
class Stamp extends StatelessWidget {
  const Stamp(this.text, {this.warning = false, this.size = 70, super.key});

  final String text;

  /// Um aviso (rápido, lento): na cor de erro, e não na de carimbo.
  final bool warning;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = warning
        ? Theme.of(context).colorScheme.error
        : AppColors.of(context).label;
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Transform.rotate(
        angle: -math.pi / 18,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          padding: EdgeInsets.all(size * .14),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
          ),
          child: Container(
            width: double.infinity,
            height: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: .5)),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(4),
                // Sem largura, o texto nunca corta uma palavra no meio: a
                // quebra é só entre palavras, e o FittedBox encolhe tudo
                // para caber no círculo.
                child: Text(
                  stampLines(text),
                  textAlign: TextAlign.center,
                  softWrap: false,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// O texto do carimbo em caixa alta, em até duas linhas, quebrando só entre
/// palavras: "FORA DO\nESTILO", "RÁPIDO". Uma palavra nunca é cortada.
String stampLines(String text) {
  final words = text.toUpperCase().split(' ');
  if (words.length < 2) return words.single;
  // A quebra que deixa as duas linhas mais parecidas.
  var best = 1;
  int longest(int at) => [
    words.take(at).join(' ').length,
    words.skip(at).join(' ').length,
  ].reduce((a, b) => a > b ? a : b);
  for (var at = 2; at < words.length; at++) {
    if (longest(at) < longest(best)) best = at;
  }
  return '${words.take(best).join(' ')}\n${words.skip(best).join(' ')}';
}
