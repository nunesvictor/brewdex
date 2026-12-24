import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/responsive/breakpoints.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/widgets/bean_icon.dart';
import 'package:brewdex/features/beans/domain/bag_left.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/beans/presentation/bean_label.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/reference_card.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Grãos, a tela inicial. Em tela larga, o detalhe do grão escolhido
/// ([selectedId]; sem escolha, o primeiro da lista) fica ao lado.
class BeansPage extends StatelessWidget {
  const BeansPage({super.key, this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    if (WindowSize.of(context).isCompact) return const _BeanList();
    return BrewDataView(
      builder: (context, data) {
        final beans = activeBeans(data);
        final shown = selectedId ?? (beans.isEmpty ? null : beans.first.id);
        return Row(
          children: [
            SizedBox(width: 400, child: _BeanList(selectedId: shown)),
            const VerticalDivider(width: 1),
            Expanded(
              child: shown == null
                  ? const SizedBox.shrink()
                  : BeanDetailPane(beanId: shown, showBack: false),
            ),
          ],
        );
      },
    );
  }
}

class _BeanList extends StatelessWidget {
  const _BeanList({this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BrewDataView(
      builder: (context, data) {
        final beans = activeBeans(data);
        return Scaffold(
          appBar: AppBar(
            // É o começo da aba: sem seta, mesmo com um grão aberto ao lado
            // (em tela larga, a rota do grão fica por cima desta).
            automaticallyImplyLeading: false,
            title: Text(l10n.beansTitle),
            actions: [
              IconButton(
                tooltip: l10n.beansArchivedTitle,
                icon: const Icon(Icons.archive_outlined),
                onPressed: () => context.go(Routes.archivedBeans),
              ),
            ],
          ),
          body: beans.isEmpty
              ? const _Empty()
              : ListView.separated(
                  // Espaço embaixo para o botão flutuante não cobrir o último.
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: beans.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) => BeanCard(
                    bean: beans[i],
                    data: data,
                    selected: beans[i].id == selectedId,
                  ),
                ),
          // Na lista vazia, o convite já tem o botão.
          floatingActionButton: beans.isEmpty
              ? null
              : FloatingActionButton.extended(
                  // Em tela larga há dois botões flutuantes na tela (lista e
                  // detalhe); sem tag, a troca de tela não tenta animá-los
                  // como o mesmo botão.
                  heroTag: null,
                  onPressed: () => context.openInApp(Routes.newBean),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.beanNew),
                ),
        );
      },
    );
  }
}

/// O cartão de um grão na lista.
class BeanCard extends ConsumerWidget {
  const BeanCard({
    required this.bean,
    required this.data,
    this.selected = false,
    super.key,
  });

  final Bean bean;
  final BrewData data;

  /// Em tela larga, o grão aberto ao lado.
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final muted = selected
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant;
    final today = ref.watch(clockProvider)();
    final left = bagLeftOf(data, bean);
    // O rótulo do pacote (#146); embaixo, a referência do método usado por
    // último (#63).
    return BeanLabel(
      bean: bean,
      facts: labelFacts(l10n, bean, today, left: left),
      freshness: freshnessOf(bean, today),
      selected: selected,
      onTap: () => context.openInApp(Routes.bean(bean.id)),
      footer: [
        if (left case final left? when left.low && !bean.archived)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 16, color: scheme.error),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    l10n.bagLow(left.doses ?? 0),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: scheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (cardReference(data, bean) case final reference?) ...[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const ReferenceBadge(),
              Text(
                // O espresso é o de sempre; os outros dizem o método.
                reference.method == BrewMethod.espresso
                    ? referenceRecipe(l10n, reference)
                    : '${methodLabel(l10n, reference.method)} · '
                          '${referenceRecipe(l10n, reference)}',
                style: AppFonts.numbers(Theme.of(context).textTheme.titleSmall),
              ),
            ],
          ),
          Text(
            referenceDetails(l10n, data, reference),
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 13),
          ),
        ] else
          Text(l10n.beanNoReference, style: TextStyle(color: muted)),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BeanIcon(size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(l10n.beansEmptyTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              l10n.beansEmptyBody,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.openInApp(Routes.newBean),
              child: Text(l10n.beanNew),
            ),
          ],
        ),
      ),
    );
  }
}
