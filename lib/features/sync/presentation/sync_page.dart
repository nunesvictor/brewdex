import 'dart:async';

import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/confirm_sheet.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:brewdex/core/widgets/stamp.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/settings/presentation/settings_page.dart';
import 'package:brewdex/features/shots/presentation/recipe_row.dart';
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
    return SettingsTile(
      icon: state.connected ? Icons.cloud_done_outlined : Icons.cloud_outlined,
      title: l10n.syncTitle,
      subtitle: syncStatus(l10n, state, ref.watch(clockProvider)()),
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
    final confirmed = await confirmSheet(
      context,
      title: l10n.syncDisconnectQuestion,
      body: l10n.syncDisconnectMessage,
      action: l10n.syncDisconnect,
    );
    if (confirmed) {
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
          // Uma coluna, não uma lista preguiçosa: a tela é curta, e o botão
          // de baixo existe mesmo fora da vista.
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.error case final problem?) ...[
                  _ErrorCard(text: syncProblemText(l10n, problem)),
                  const SizedBox(height: 16),
                ],
                if (state.connected)
                  ..._connected(state)
                else if (state.awaitingCode)
                  const _PasteCode()
                else
                  ..._off(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _off() {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return [
      // O convite (#148): o celular e o computador ligados pela nuvem.
      Center(
        child: SyncArt(color: scheme.onSurface, accent: scheme.primary),
      ),
      const SizedBox(height: 16),
      Text(
        l10n.syncPitchTitle,
        textAlign: TextAlign.center,
        style: AppFonts.numbers(theme.textTheme.titleLarge),
      ),
      const SizedBox(height: 8),
      Text(l10n.syncLocalOnly, textAlign: TextAlign.center, style: muted),
      const SizedBox(height: 20),
      _Panel(
        children: [
          for (final benefit in [
            l10n.syncBenefitDevices,
            l10n.syncBenefitBackup,
            l10n.syncBenefitFolder,
            l10n.syncBenefitOffline,
          ])
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: 20,
                  color: scheme.primary,
                ),
                Expanded(child: Text(benefit)),
              ],
            ),
        ],
      ),
      const SizedBox(height: 24),
      BigButton(
        label: l10n.syncConnect,
        onPressed: () => ref.read(syncControllerProvider.notifier).connect(),
      ),
      const SizedBox(height: 10),
      Text(
        l10n.syncTurnOffAnytime,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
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
    final data = ref.watch(brewDataProvider).value;
    // O carimbo do estado (#148): em dia, indo, sem rede ou o erro.
    final (stamp, warning) = switch (state.phase) {
      SyncPhase.syncing => (l10n.syncStampBusy, false),
      SyncPhase.offline => (l10n.syncStampOffline, true),
      SyncPhase.error => (l10n.syncStampError, true),
      _ => (l10n.syncStampOk, false),
    };
    return [
      _Panel(
        children: [
          Row(
            spacing: 14,
            children: [
              Stamp(stamp, warning: warning, size: 58),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      syncStatus(l10n, state, ref.watch(clockProvider)()),
                      style: AppFonts.numbers(theme.textTheme.titleMedium),
                    ),
                    Text(switch (state.account) {
                      final account? => l10n.syncDropboxOf(account),
                      null => l10n.syncDropbox,
                    }, style: muted),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      // O que foi sincronizado, em linhas pontilhadas.
      if (data != null) ...[
        const SizedBox(height: 12),
        _Panel(
          spacing: 0,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: MenuLabel(l10n.syncSavedHere),
            ),
            RecipeRow(label: l10n.beansTitle, value: '${data.beans.length}'),
            RecipeRow(label: l10n.shotsTitle, value: '${data.shots.length}'),
            RecipeRow(
              label: l10n.grindersTitle,
              value: '${data.grinders.length}',
            ),
            RecipeRow(label: l10n.milksTitle, value: '${data.milks.length}'),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(l10n.syncFile, style: theme.textTheme.bodySmall),
            ),
          ],
        ),
      ],
      const SizedBox(height: 16),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: syncing
            ? null
            : () => ref.read(syncControllerProvider.notifier).sync(),
        icon: const Icon(Icons.sync),
        label: Text(l10n.syncNow),
      ),
      const SizedBox(height: 8),
      Text(
        l10n.syncWhen,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 16),
      Center(
        child: TextButton(
          style: TextButton.styleFrom(foregroundColor: scheme.error),
          onPressed: _disconnect,
          child: Text(l10n.syncDisconnect),
        ),
      ),
      Text(l10n.syncDisconnectNote, textAlign: TextAlign.center, style: muted),
    ];
  }
}

/// O desenho do convite (#148): o celular e o computador, ligados por uma
/// nuvem com traços.
class SyncArt extends StatelessWidget {
  const SyncArt({required this.color, required this.accent, super.key});

  final Color color;
  final Color accent;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: const Size(200, 84),
      painter: SyncArtPainter(color: color, accent: accent),
    ),
  );
}

class SyncArtPainter extends CustomPainter {
  const SyncArtPainter({required this.color, required this.accent});

  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    // O celular, à esquerda.
    canvas
      ..drawRRect(RRect.fromLTRBR(4, 4, 40, 80, const Radius.circular(6)), line)
      ..drawLine(const Offset(18, 72), const Offset(26, 72), line)
      // O computador, à direita: a tela e a base.
      ..drawRRect(
        RRect.fromLTRBR(124, 20, 188, 66, const Radius.circular(4)),
        line,
      )
      ..drawLine(const Offset(114, 76), const Offset(198, 76), line);
    // A nuvem, no meio.
    final cloud = Path()
      ..moveTo(76, 44)
      ..arcToPoint(const Offset(82, 30), radius: const Radius.circular(8))
      ..arcToPoint(const Offset(100, 26), radius: const Radius.circular(11))
      ..arcToPoint(const Offset(112, 44), radius: const Radius.circular(9))
      ..close();
    canvas.drawPath(cloud, line..color = accent);
    // Os traços que ligam os dois à nuvem.
    final dash = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final (from, to) in [
      (const Offset(44, 52), const Offset(74, 42)),
      (const Offset(114, 42), const Offset(122, 46)),
    ]) {
      const steps = 4;
      for (var i = 0; i < steps; i++) {
        final a = Offset.lerp(from, to, i / steps)!;
        final b = Offset.lerp(from, to, (i + .5) / steps)!;
        canvas.drawLine(a, b, dash);
      }
    }
  }

  @override
  bool shouldRepaint(SyncArtPainter old) =>
      old.color != color || old.accent != accent;
}

/// O quadro de fundo creme, com os itens espaçados.
/// App do iPhone (#193): o login abriu fora do app e o Dropbox mostra um
/// código; a pessoa cola aqui. Como o do iShinyDex (frontend#420).
class _PasteCode extends ConsumerStatefulWidget {
  const _PasteCode();

  @override
  ConsumerState<_PasteCode> createState() => _PasteCodeState();
}

class _PasteCodeState extends ConsumerState<_PasteCode> {
  final _code = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_code.text.trim().isEmpty) return;
    setState(() => _sending = true);
    await ref.read(syncControllerProvider.notifier).pasteCode(_code.text);
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final controller = ref.read(syncControllerProvider.notifier);
    return _Panel(
      children: [
        Row(
          spacing: 12,
          children: [
            const Icon(Icons.key_outlined),
            Expanded(
              child: Text(
                l10n.syncPasteCode,
                style: theme.textTheme.titleMedium,
              ),
            ),
          ],
        ),
        Text(l10n.syncPasteCodeHelp),
        TextField(
          controller: _code,
          enabled: !_sending,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: l10n.syncCode,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => unawaited(_finish()),
        ),
        ListenableBuilder(
          listenable: _code,
          builder: (context, _) => FilledButton(
            onPressed: _sending || _code.text.trim().isEmpty ? null : _finish,
            child: Text(l10n.syncFinishLogin),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: _sending ? null : controller.connectWithCode,
              child: Text(l10n.syncOpenAgain),
            ),
            TextButton(
              onPressed: _sending ? null : controller.cancelCode,
              child: Text(l10n.syncCancelLogin),
            ),
          ],
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.children, this.spacing = 12});

  final List<Widget> children;
  final double spacing;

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
        spacing: spacing,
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
