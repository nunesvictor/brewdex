import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/beans/domain/bag_left.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:material_ui/material_ui.dart';

/// Quanto resta no pacote, no detalhe do grão (#32): "Restam ~160 g", a
/// barra e quantas doses ainda saem. Quando não sai mais uma dose, sugere
/// arquivar ([onArchive]; `null` num grão já arquivado).
class BagLeftCard extends StatelessWidget {
  const BagLeftCard({required this.left, this.onArchive, super.key});

  final BagLeft left;
  final VoidCallback? onArchive;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = TextStyle(color: scheme.onSurfaceVariant, fontSize: 13);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // O pacote desenhado (#146), cheio até onde ainda há café.
            Padding(
              padding: const EdgeInsets.only(right: 14, top: 2),
              child: CustomPaint(
                size: const Size(32, 42),
                painter: BagPainter(
                  fraction: left.fraction,
                  ink: scheme.onSurfaceVariant,
                  coffee: (left.low ? scheme.error : scheme.primary).withValues(
                    alpha: .35,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          l10n.bagLeft(left.leftGrams.round().toString()),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        l10n.bagOf(formatGramsShort(l10n, left.bagGrams)),
                        style: muted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: left.fraction,
                      minHeight: 8,
                      color: left.low ? scheme.error : scheme.primary,
                      backgroundColor: scheme.outlineVariant,
                    ),
                  ),
                  if ((left.doses, left.doseGrams) case (
                    final doses?,
                    final dose?,
                  )) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.bagDoses(doses, formatGramsShort(l10n, dose)),
                      style: muted,
                    ),
                  ],
                  if (left.empty && onArchive != null) ...[
                    const Divider(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.bagEmpty,
                            style: TextStyle(color: scheme.error),
                          ),
                        ),
                        OutlinedButton(
                          onPressed: onArchive,
                          child: Text(l10n.actionArchive),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Um pacote de café de pé, com a válvula e a etiqueta, cheio até
/// [fraction].
class BagPainter extends CustomPainter {
  const BagPainter({
    required this.fraction,
    required this.ink,
    required this.coffee,
  });

  final double fraction;
  final Color ink;
  final Color coffee;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final body = RRect.fromLTRBR(2, 6, w - 2, h - 1, const Radius.circular(3));
    final level = body.bottom - (body.height - 4) * fraction.clamp(0, 1);
    canvas
      ..save()
      ..clipRRect(body)
      ..drawRect(Rect.fromLTRB(0, level, w, h), Paint()..color = coffee)
      ..restore();
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas
      // O corpo e a dobra de cima.
      ..drawRRect(body, line)
      ..drawLine(const Offset(2, 10), Offset(w - 2, 10), line)
      // A válvula.
      ..drawCircle(Offset(w / 2, 16), 2.2, line)
      // A etiqueta.
      ..drawRect(Rect.fromLTRB(7, 22, w - 7, 32), line);
  }

  @override
  bool shouldRepaint(BagPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.ink != ink ||
      oldDelegate.coffee != coffee;
}
