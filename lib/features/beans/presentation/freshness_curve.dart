import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:brewdex/features/beans/presentation/bean_text.dart';
import 'package:material_ui/material_ui.dart';

/// O frescor no detalhe do grão (#146): a curva com a faixa dourada do auge
/// e o ponto de hoje, e embaixo, em uma frase, o que ela quer dizer. Sem a
/// data de torra não há curva: só a abertura.
class FreshnessCard extends StatelessWidget {
  const FreshnessCard({required this.bean, required this.today, super.key});

  final Bean bean;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final band = peakDays(bean);
    final sentence = [
      if (bean.roastDate == null)
        l10n.freshNoRoast
      else if (bean.ground)
        l10n.freshBandGround(band.end)
      else
        l10n.freshBand(band.start, band.end),
      if (bean.openedDate case final opened?)
        l10n.freshOpenedSentence(daysSince(opened, today)),
    ].join(' ');
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              children: [
                Expanded(child: MenuLabel(l10n.freshTitle)),
                if (bean.roastDate case final date?)
                  Text(
                    l10n.freshRoastedOn(formatDayMonth(l10n, date)),
                    style: muted,
                  ),
              ],
            ),
            if (bean.roastDate case final date?)
              FreshnessCurve(
                days: daysSince(date, today),
                band: band,
                label: l10n.freshCurveLabel(
                  _stateLabel(l10n, freshnessOf(bean, today)),
                  daysSince(date, today),
                ),
              ),
            Text(sentence, style: muted),
          ],
        ),
      ),
    );
  }
}

String _stateLabel(AppLocalizations l10n, Freshness? freshness) =>
    switch (freshness) {
      Freshness.resting => l10n.freshResting,
      Freshness.peak => l10n.freshPeak,
      Freshness.openedRecently => l10n.freshOpenedRecently,
      Freshness.finishSoon => l10n.freshFinishSoon,
      Freshness.past || null => l10n.freshPast,
    }.toLowerCase();

/// A curva em si: sobe enquanto o café descansa, fica no alto no auge e
/// desce depois. A régua embaixo marca os dias da torra.
class FreshnessCurve extends StatelessWidget {
  const FreshnessCurve({
    required this.days,
    required this.band,
    required this.label,
    super.key,
  });

  /// Dias desde a torra: o ponto de hoje.
  final int days;
  final ({int start, int end}) band;

  /// O que o leitor de tela diz no lugar do desenho.
  final String label;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    return Semantics(
      label: label,
      image: true,
      excludeSemantics: true,
      child: SizedBox(
        height: 130,
        width: double.infinity,
        child: CustomPaint(
          painter: FreshnessCurvePainter(
            days: days,
            band: band,
            ink: theme.colorScheme.onSurface,
            muted: theme.colorScheme.onSurfaceVariant,
            bandColor: colors.highlightContainer,
            point: colors.label,
            todayText: l10n.freshToday(days),
            peakText: l10n.freshPeak.toUpperCase(),
          ),
        ),
      ),
    );
  }
}

class FreshnessCurvePainter extends CustomPainter {
  const FreshnessCurvePainter({
    required this.days,
    required this.band,
    required this.ink,
    required this.muted,
    required this.bandColor,
    required this.point,
    required this.todayText,
    required this.peakText,
  });

  final int days;
  final ({int start, int end}) band;
  final Color ink;
  final Color muted;
  final Color bandColor;
  final Color point;
  final String todayText;
  final String peakText;

  @override
  void paint(Canvas canvas, Size size) {
    const top = 22.0;
    const axis = 18.0;
    final bottom = size.height - axis;
    final end = curveEnd(days);
    double x(num day) => 8 + (size.width - 16) * day / end;
    const high = top + 8;
    final low = bottom - 6;

    // A faixa do auge, em dourado, com o nome embaixo.
    canvas.drawRect(
      Rect.fromLTRB(x(band.start), high, x(band.end), bottom),
      Paint()..color = bandColor,
    );
    _text(
      canvas,
      peakText,
      Offset((x(band.start) + x(band.end)) / 2, bottom - 14),
      TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w600,
        letterSpacing: 1,
        color: muted,
      ),
    );

    // A curva: sobe no descanso, fica no alto no auge e cai devagar.
    double y(num day) {
      if (day < band.start) {
        return low - (low - high) * Curves.easeOut.transform(day / band.start);
      }
      if (day <= band.end) return high;
      return high + (low - high) * ((day - band.end) / (end - band.end));
    }

    final path = Path()..moveTo(x(0), y(0));
    for (var day = 1; day <= end; day++) {
      path.lineTo(x(day), y(day));
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // A régua dos dias.
    // As marcas da faixa ficam sempre; a do meio, só se não ficar colada.
    final middle = end ~/ 3 * 2;
    final ticks = {
      0,
      band.start,
      band.end,
      if (middle - band.end >= 8 && end - middle >= 8) middle,
      end,
    };
    for (final day in ticks) {
      _text(
        canvas,
        '$day',
        Offset(x(day), bottom + 4),
        TextStyle(fontSize: 10, color: muted),
      );
    }

    // Hoje: o ponto na curva, a linha tracejada e o rótulo em cima.
    final today = days.clamp(0, end);
    final dash = Paint()
      ..color = point
      ..strokeWidth = 1;
    for (var dy = top; dy < bottom; dy += 5) {
      canvas.drawLine(Offset(x(today), dy), Offset(x(today), dy + 2.5), dash);
    }
    canvas.drawCircle(Offset(x(today), y(today)), 4.5, Paint()..color = point);
    _text(
      canvas,
      todayText,
      Offset(x(today).clamp(40, size.width - 40), 2),
      TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: ink),
    );
  }

  /// Um texto centrado em [at] (em cima dele).
  void _text(Canvas canvas, String text, Offset at, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, at - Offset(painter.width / 2, 0));
  }

  @override
  bool shouldRepaint(FreshnessCurvePainter oldDelegate) =>
      oldDelegate.days != days ||
      oldDelegate.band != band ||
      oldDelegate.ink != ink ||
      oldDelegate.bandColor != bandColor ||
      oldDelegate.todayText != todayText;
}
