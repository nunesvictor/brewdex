import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/core/widgets/save_action.dart';
import 'package:brewdex/features/beans/beans_providers.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/presentation/bean_title.dart';
import 'package:brewdex/features/beans/presentation/process_label.dart';
import 'package:brewdex/features/local/presentation/brew_data_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Grãos → Arquivados: os pacotes que acabaram, para desarquivar.
class ArchivedBeansPage extends ConsumerWidget {
  const ArchivedBeansPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.beansArchivedTitle)),
      body: BrewDataView(
        builder: (context, data) {
          final beans = archivedBeans(data);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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
              for (final bean in beans)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                      title: BeanTitleText(bean),
                      subtitle: Text(
                        [
                          bean.roaster,
                          if (bean.process case final process?)
                            process.label(l10n),
                          l10n.beanShotCount(shotsOfBean(data, bean.id)),
                        ].join(' · '),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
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
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
