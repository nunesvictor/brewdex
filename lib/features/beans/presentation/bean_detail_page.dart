import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/responsive/breakpoints.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:brewdex/core/widgets/save_action.dart';
import 'package:brewdex/features/beans/beans_providers.dart';
import 'package:brewdex/features/beans/domain/bag_left.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/domain/freshness.dart';
import 'package:brewdex/features/beans/presentation/bag_left_card.dart';
import 'package:brewdex/features/beans/presentation/bean_text.dart';
import 'package:brewdex/features/beans/presentation/bean_title.dart';
import 'package:brewdex/features/beans/presentation/beans_page.dart';
import 'package:brewdex/features/beans/presentation/freshness_chip.dart';
import 'package:brewdex/features/beans/presentation/pack_notes_card.dart';
import 'package:brewdex/features/beans/presentation/process_label.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/reference_card.dart';
import 'package:brewdex/features/shots/presentation/shot_list.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A rota de um grão: no celular, a tela do grão; em tela larga, a lista
/// com o grão aberto ao lado.
class BeanDetailPage extends StatelessWidget {
  const BeanDetailPage({
    required this.beanId,
    this.openedInApp = false,
    super.key,
  });

  final String beanId;

  /// Aberto de dentro do app (da lista): Arquivar volta no histórico (#51).
  final bool openedInApp;

  @override
  Widget build(BuildContext context) => WindowSize.of(context).isCompact
      ? BeanDetailPane(beanId: beanId, openedInApp: openedInApp)
      : BeansPage(selectedId: beanId);
}

enum _Action { edit, newPack, archive }

/// "Nova extração": espresso ou coado (#63), numa folha embaixo.
Future<void> _chooseMethod(BuildContext context, String beanId) async {
  final l10n = context.l10n;
  final method = await showModalBottomSheet<BrewMethod>(
    context: context,
    // Por cima da barra de navegação, como no mock.
    useRootNavigator: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: MenuLabel(l10n.shotNew),
          ),
          // Cada método com a sua ilustração (#141).
          for (final (method, hint) in [
            (BrewMethod.espresso, l10n.methodEspressoHint),
            (BrewMethod.pourOver, l10n.methodPourOverHint),
            (BrewMethod.frenchPress, l10n.methodFrenchPressHint),
          ])
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: CoffeeArtView(methodArt(method), width: 56),
              title: Text(methodLabel(l10n, method)),
              subtitle: Text(hint),
              onTap: () => Navigator.of(context).pop(method),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (method == null || !context.mounted) return;
  context.openInApp(Routes.newShot(beanId, method: method));
}

/// Os dados de um grão. As extrações (#8) e a referência (#9) entram
/// embaixo.
class BeanDetailPane extends ConsumerWidget {
  const BeanDetailPane({
    required this.beanId,
    this.showBack = true,
    this.openedInApp = false,
    super.key,
  });

  final String beanId;

  /// Aberto da lista, no celular: Arquivar volta à lista no histórico.
  final bool openedInApp;

  /// No celular, a seta de voltar; em tela larga, a lista já está ao lado.
  final bool showBack;

  Future<void> _archive(BuildContext context, WidgetRef ref, Bean bean) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(beanActionsProvider);
    final archived = await runSave(
      context,
      () => actions.setArchived(bean.id, archived: true),
    );
    if (!archived || !context.mounted) return;
    // O grão arquivado não volta com o voltar do navegador (#51).
    context.leave(ref, Routes.home, openedInApp: openedInApp);
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.beanArchived(beanTitle(bean))),
        // Com um botão, o Flutter deixa o aviso na tela até alguém tocar
        // nele (persist); um Desfazer some sozinho depois de alguns
        // segundos (#25).
        persist: false,
        action: SnackBarAction(
          label: l10n.actionUndo,
          onPressed: () => actions.setArchived(bean.id, archived: false),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return BrewDataView(
      builder: (context, data) {
        final bean = beanById(data, beanId);
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: showBack,
            actions: [
              // Arquivado, só o novo pacote (#106): o que acabou e foi
              // comprado de novo.
              if (bean != null)
                PopupMenuButton<_Action>(
                  tooltip: l10n.beanActions(beanTitle(bean)),
                  onSelected: (action) => switch (action) {
                    _Action.edit => context.openInApp(Routes.editBean(bean.id)),
                    _Action.newPack => context.openInApp(
                      Routes.newPackOf(bean.id),
                    ),
                    _Action.archive => _archive(context, ref, bean),
                  },
                  itemBuilder: (_) => [
                    if (!bean.archived)
                      PopupMenuItem(
                        value: _Action.edit,
                        child: ListTile(
                          leading: const Icon(Icons.edit_outlined),
                          title: Text(l10n.actionEdit),
                        ),
                      ),
                    PopupMenuItem(
                      value: _Action.newPack,
                      child: ListTile(
                        leading: const Icon(Icons.content_copy_outlined),
                        title: Text(l10n.beanNewPack),
                      ),
                    ),
                    if (!bean.archived)
                      PopupMenuItem(
                        value: _Action.archive,
                        child: ListTile(
                          leading: const Icon(Icons.archive_outlined),
                          title: Text(l10n.actionArchive),
                        ),
                      ),
                  ],
                ),
            ],
          ),
          body: bean == null
              ? Center(child: Text(l10n.beanNotFound))
              : _Details(
                  bean: bean,
                  data: data,
                  onArchive: () => _archive(context, ref, bean),
                ),
          // Grão arquivado: o pacote acabou, sem extração nova.
          floatingActionButton: bean == null || bean.archived
              ? null
              : FloatingActionButton.extended(
                  // Em tela larga há dois botões flutuantes na tela (lista e
                  // detalhe); sem tag, a troca de tela não tenta animá-los
                  // como o mesmo botão.
                  heroTag: null,
                  onPressed: () => _chooseMethod(context, bean.id),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.shotNew),
                ),
        );
      },
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({
    required this.bean,
    required this.data,
    required this.onArchive,
  });

  final Bean bean;
  final BrewData data;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final today = ref.watch(clockProvider)();
    final facts = [
      if (bean.ground) l10n.beanGround,
      // A origem que já está no nome não se repete (#127).
      ?shownOrigin(bean),
      if (bean.process case final process?) process.label(l10n),
      if (bean.roastLevel case final level?)
        l10n.beanRoastFact(level.label(l10n).toLowerCase()),
      // A variedade vai no título, junto do nome (#111).
    ].join(' · ');
    final shots = shotsOfBean(data, bean.id);
    return ListView(
      // Espaço embaixo para o botão flutuante não cobrir a última extração.
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 96),
      children: [
        Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // O torrefador como rótulo e os grãos de enfeite (#141).
                Row(
                  children: [
                    Expanded(child: MenuLabel(bean.roaster)),
                    const CoffeeBeans(size: 32),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    BeanTitleText(bean, style: theme.textTheme.headlineSmall),
                    if (freshnessOf(bean, today) case final freshness?)
                      FreshnessChip(freshness),
                  ],
                ),
                if (facts.isNotEmpty) Text(facts, style: muted),
                if (bean.roastDate case final date?)
                  Text(
                    l10n.roastedOn(
                      formatDate(l10n, date),
                      l10n.daysAgo(daysSince(date, today)),
                    ),
                    style: muted,
                  ),
                if (bean.openedDate case final date?)
                  Text(
                    l10n.openedOn(
                      formatDate(l10n, date),
                      l10n.daysAgo(daysSince(date, today)),
                    ),
                    style: muted,
                  ),
                if (bean.notes case final notes?) ...[
                  const SizedBox(height: 8),
                  Text(notes),
                ],
                // O pacote e a xícara (#77).
                if (bean.packNotes.isNotEmpty ||
                    tastedFlavors(data, bean).isNotEmpty) ...[
                  const SizedBox(height: 16),
                  PackNotesCard(
                    packNotes: Flavor.fromIds(bean.packNotes),
                    tasted: tastedFlavors(data, bean),
                  ),
                ],
                if (bagLeftOf(data, bean) case final left?) ...[
                  const SizedBox(height: 16),
                  BagLeftCard(
                    left: left,
                    onArchive: bean.archived ? null : onArchive,
                  ),
                ],
                const Divider(height: 32),
                // Uma receita de referência por método (#63).
                for (final reference in referenceShots(data, bean)) ...[
                  ReferenceCard(beanId: bean.id, shot: reference, data: data),
                  const SizedBox(height: 12),
                ],
                if (referenceShots(data, bean).isNotEmpty)
                  const SizedBox(height: 8)
                else if (shots > 0) ...[
                  const ReferenceHint(),
                  const SizedBox(height: 20),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(child: MenuLabel(l10n.shotsTitle)),
                    if (shots > 0)
                      Text(l10n.beanShotCount(shots), style: muted),
                  ],
                ),
                const SizedBox(height: 8),
                ShotList(
                  beanId: bean.id,
                  data: data,
                  references: bean.references.values.toSet(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
