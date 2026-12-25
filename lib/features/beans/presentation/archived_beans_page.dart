import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/responsive/floating_bar.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/widgets/save_action.dart';
import 'package:brewdex/features/beans/beans_providers.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/presentation/bean_label.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Grãos → Arquivados: os pacotes que acabaram, para desarquivar.
class ArchivedBeansPage extends ConsumerWidget {
  const ArchivedBeansPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final today = ref.watch(clockProvider)();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.beansArchivedTitle)),
      body: BrewDataView(
        builder: (context, data) {
          final beans = archivedBeans(data);
          return ListView(
            padding: EdgeInsets.fromLTRB(16, 4, 16, listBottom(context)),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Text(
                  beans.isEmpty
                      ? l10n.beansArchivedEmpty
                      : l10n.beansArchivedHint,
                  style: muted,
                ),
              ),
              // O cartão novo do grão (v1.0.1), apagado: o pacote acabou.
              // Em vez da idade, quando acabou (a última extração).
              for (final bean in beans)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Opacity(
                        opacity: .7,
                        child: BeanLabel(
                          bean: bean,
                          facts: [
                            for (final fact in labelFacts(l10n, bean, today))
                              if (!fact.age) fact,
                            if (shotsOfBeanNewestFirst(data, bean.id) case [
                              final last,
                              ...,
                            ])
                              _finished(l10n, last.createdAt),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          // Acabou e comprou de novo (#106).
                          IconButton(
                            tooltip: l10n.beanNewPack,
                            icon: const Icon(Icons.content_copy_outlined),
                            onPressed: () =>
                                context.openInApp(Routes.newPackOf(bean.id)),
                          ),
                          TextButton(
                            onPressed: () => runSave(
                              context,
                              () => ref
                                  .read(beanActionsProvider)
                                  .setArchived(bean.id, archived: false),
                            ),
                            child: Text(l10n.actionUnarchive),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// "acabou em 02/12": o dia da última extração do pacote arquivado.
LabelFact _finished(AppLocalizations l10n, DateTime when) {
  final day = DateFormat.Md(l10n.localeName).format(when.toLocal());
  return (text: l10n.labelFinished(day), bold: day, age: false);
}
