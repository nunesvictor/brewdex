import 'dart:async';

import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/features/sync/domain/sync_engine.dart';
import 'package:brewdex/features/sync/presentation/sync_text.dart';
import 'package:brewdex/features/sync/sync_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Ajustes → Dados → Sincronização: a linha com o estado, que abre a
/// [SyncPage] (#44).
class SyncTile extends ConsumerWidget {
  const SyncTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(syncControllerProvider);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      leading: const Icon(Icons.sync),
      title: Text(l10n.syncTitle),
      subtitle: Text(syncStatus(l10n, state, ref.watch(clockProvider)())),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.go(Routes.sync),
    );
  }
}

/// A tela de Sincronização: ligar (conectar ao Dropbox) ou, conectado, o
/// estado, Sincronizar agora e Desconectar. Como a do iShinyDex.
class SyncPage extends ConsumerStatefulWidget {
  const SyncPage({super.key});

  @override
  ConsumerState<SyncPage> createState() => _SyncPageState();
}

class _SyncPageState extends ConsumerState<SyncPage> {
  @override
  void initState() {
    super.initState();
    // A primeira conexão com dados nos dois lados pede uma escolha.
    ref.listenManual(syncControllerProvider.select((s) => s.firstSync), (
      _,
      choice,
    ) {
      if (choice != null) unawaited(_askFirstSync(choice));
    }, fireImmediately: true);
  }

  Future<void> _askFirstSync(FirstSyncChoice choice) async {
    final controller = ref.read(syncControllerProvider.notifier);
    // Depois do quadro: o listener pode disparar durante a montagem.
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    final mode = await showDialog<FirstSync>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FirstSyncDialog(choice: choice),
    );
    await controller.resolveFirstSync(mode);
  }

  Future<void> _disconnect() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.syncDisconnectQuestion),
        content: Text(l10n.syncDisconnectMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.actionCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.syncDisconnect),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      await ref.read(syncControllerProvider.notifier).disconnect();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(syncControllerProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncTitle)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              if (state.error case final problem?) ...[
                _ErrorCard(text: syncProblemText(l10n, problem)),
                const SizedBox(height: 16),
              ],
              if (state.connected) ..._connected(state) else ..._off(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _off() {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return [
      Text(l10n.syncLocalOnly, style: muted),
      const SizedBox(height: 16),
      _Panel(
        children: [
          Text.rich(
            TextSpan(
              text: l10n.syncWithDropbox,
              style: theme.textTheme.titleMedium,
              children: [
                TextSpan(
                  text: '  ${l10n.syncOptional}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          for (final benefit in [
            l10n.syncBenefitDevices,
            l10n.syncBenefitBackup,
            l10n.syncBenefitFolder,
            l10n.syncBenefitOffline,
          ])
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.check, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(child: Text(benefit)),
              ],
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: () =>
                  ref.read(syncControllerProvider.notifier).connect(),
              child: Text(l10n.syncConnect),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Text(l10n.syncTurnOffAnytime, style: muted),
    ];
  }

  List<Widget> _connected(SyncState state) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final syncing = state.phase == SyncPhase.syncing;
    return [
      _Panel(
        children: [
          Row(
            children: [
              Icon(Icons.cloud_done_outlined, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(switch (state.account) {
                  final account? => l10n.syncDropboxOf(account),
                  null => l10n.syncDropbox,
                }, style: theme.textTheme.titleMedium),
              ),
            ],
          ),
          Text(
            syncStatus(l10n, state, ref.watch(clockProvider)()),
            style: muted,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: syncing
                  ? null
                  : () => ref.read(syncControllerProvider.notifier).sync(),
              icon: const Icon(Icons.sync),
              label: Text(l10n.syncNow),
            ),
          ),
          Text(l10n.syncWhen, style: theme.textTheme.bodySmall),
        ],
      ),
      const SizedBox(height: 20),
      Text(
        l10n.syncInDropbox,
        style: theme.textTheme.titleSmall?.copyWith(color: scheme.primary),
      ),
      const SizedBox(height: 4),
      Text(l10n.syncFile, style: muted),
      const Divider(height: 32),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
          onPressed: _disconnect,
          child: Text(l10n.syncDisconnect),
        ),
      ),
      const SizedBox(height: 8),
      Text(l10n.syncDisconnectNote, style: muted),
    ];
  }
}

/// O quadro de fundo creme, com os itens espaçados.
class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: children,
      ),
    ),
  );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(
              context.l10n.syncFailed,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: scheme.onErrorContainer,
              ),
            ),
            Text(text, style: TextStyle(color: scheme.onErrorContainer)),
          ],
        ),
      ),
    );
  }
}

/// Primeira conexão com dados nos dois lados: juntar (o padrão), usar só os
/// do Dropbox ou só os daqui. Cancelar desconecta.
class _FirstSyncDialog extends StatefulWidget {
  const _FirstSyncDialog({required this.choice});

  final FirstSyncChoice choice;

  @override
  State<_FirstSyncDialog> createState() => _FirstSyncDialogState();
}

class _FirstSyncDialogState extends State<_FirstSyncDialog> {
  FirstSync _mode = FirstSync.merge;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final options = [
      (FirstSync.merge, l10n.syncFirstMerge, l10n.syncFirstMergeHint),
      (
        FirstSync.useRemote,
        l10n.syncFirstUseRemote,
        l10n.syncFirstUseRemoteHint,
      ),
      (FirstSync.useLocal, l10n.syncFirstUseLocal, l10n.syncFirstUseLocalHint),
    ];
    return AlertDialog(
      title: Text(l10n.syncFirstTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            Text.rich(
              TextSpan(
                text: '${l10n.syncInDropbox}: ',
                style: const TextStyle(fontWeight: FontWeight.w500),
                children: [
                  TextSpan(
                    text: syncCounts(l10n, widget.choice.remote),
                    style: const TextStyle(fontWeight: FontWeight.w400),
                  ),
                ],
              ),
            ),
            Text.rich(
              TextSpan(
                text: '${l10n.syncOnThisDevice}: ',
                style: const TextStyle(fontWeight: FontWeight.w500),
                children: [
                  TextSpan(
                    text: syncCounts(l10n, widget.choice.local),
                    style: const TextStyle(fontWeight: FontWeight.w400),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            RadioGroup<FirstSync>(
              groupValue: _mode,
              onChanged: (mode) => setState(() => _mode = mode!),
              child: Column(
                children: [
                  for (final (mode, title, hint) in options)
                    RadioListTile<FirstSync>(
                      value: mode,
                      contentPadding: EdgeInsets.zero,
                      title: Text(title),
                      subtitle: Text(hint, style: muted),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_mode),
          child: Text(l10n.actionContinue),
        ),
      ],
    );
  }
}
