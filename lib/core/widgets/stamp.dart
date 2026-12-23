import 'dart:math' as math;

import 'package:brewdex/core/theme/app_palette.dart';
import 'package:material_ui/material_ui.dart';

/// O carimbo (#143): um selo redondo, inclinado, com o texto em caixa alta,
/// como o de uma cafeteria. Diz como ficou ("no alvo", "rápido").
class Stamp extends StatelessWidget {
  const Stamp(this.text, {this.size = 70, super.key});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.of(context).label;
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
                child: Text(
                  text.toUpperCase(),
                  textAlign: TextAlign.center,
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
