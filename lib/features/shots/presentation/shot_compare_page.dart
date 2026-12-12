import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/shot_compare.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Duas extrações do mesmo grão lado a lado (#95), com o que mudou
/// destacado na coluna desta.
class ShotComparePage extends StatelessWidget {
  const ShotComparePage({
    required this.beanId,
    required this.shotId,
    required this.otherId,
    this.openedInApp = false,
    super.key,
  });

  final String beanId;
  final String shotId;
  final String otherId;

  /// Aberta de dentro do app: trocar a outra mantém a marca (#51).
  final bool openedInApp;

  @override
  Widget build(BuildContext context) => BrewDataView(
    builder: (context, data) => switch ((
      beanById(data, beanId),
      shotById(data, shotId),
      shotById(data, otherId),
    )) {
      (final bean?, final a?, final b?)
          when a.beanId == bean.id && b.beanId == bean.id && a.id != b.id =>
        _Compare(data: data, bean: bean, a: a, b: b, openedInApp: openedInApp),
      _ => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(context.l10n.shotNotFound)),
      ),
    },
  );
}

class _Compare extends ConsumerWidget {
  const _Compare({
    required this.data,
    required this.bean,
    required this.a,
    required this.b,
    required this.openedInApp,
  });

  final BrewData data;
  final Bean bean;
  final Shot a;
  final Shot b;
  final bool openedInApp;

  Future<void> _swap(BuildContext context, DateTime now) async {
    final id = await pickCompareShot(
      context,
      data: data,
      bean: bean,
      shot: a,
      now: now,
    );
    if (id == null || !context.mounted) return;
    // Troca a tela, sem uma entrada nova no histórico.
    Router.neglect(
      context,
      () => context.go(
        Routes.compareShots(bean.id, a.id, id),
        extra: openedInApp,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final now = ref.watch(clockProvider)();
    final rows = compareRows(l10n, data, bean, a, b);
    final bIsReference = bean.references[b.method] == b.id;
    final line = BorderSide(color: theme.colorScheme.outlineVariant);
    // A nota vem embaixo, menor e em cinza (#123); no destaque, na cor dele.
    Widget cell(String text, {String? note, TextStyle? style, Color? color}) =>
        Container(
          color: color,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: style),
              if (note != null)
                Text(
                  note,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: style?.color ?? theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.shotCompare)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${beanTitle(bean)} · ${methodLabel(l10n, a.method)}',
                    style: muted,
                  ),
                  const SizedBox(height: 8),
                  Table(
                    columnWidths: const {
                      0: FlexColumnWidth(0.9),
                      1: FlexColumnWidth(),
                      2: FlexColumnWidth(),
                    },
                    border: TableBorder(horizontalInside: line),
                    // O destaque ocupa a linha inteira, mesmo quando a outra quebra.
                    defaultVerticalAlignment: TableCellVerticalAlignment.fill,
                    children: [
                      TableRow(
                        children: [
                          const SizedBox.shrink(),
                          cell(
                            l10n.compareThis(shotWhen(l10n, a.createdAt, now)),
                            style: theme.textTheme.labelLarge,
                          ),
                          cell(
                            [
                              if (bIsReference) '★ ${l10n.referenceBadge}',
                              shotWhen(l10n, b.createdAt, now),
                            ].join(' · '),
                            style: theme.textTheme.labelLarge,
                          ),
                        ],
                      ),
                      for (final row in rows)
                        TableRow(
                          children: [
                            cell(row.label, style: muted),
                            // O que mudou ganha o destaque na coluna desta.
                            if (row.a == row.b && row.aNote == row.bNote)
                              cell(row.a, note: row.aNote)
                            else
                              cell(
                                row.a,
                                note: row.aNote,
                                color: colors.highlightContainer,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: colors.onHighlightContainer,
                                ),
                              ),
                            cell(row.b, note: row.bNote),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.compareNotesHint,
                    style: muted.copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () => _swap(context, now),
                      icon: const Icon(Icons.compare_arrows),
                      label: Text(l10n.compareSwap),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
