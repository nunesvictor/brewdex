import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/local/domain/backup.dart';
import 'package:brewdex/features/local/domain/brew_file.dart';
import 'package:brewdex/features/local/domain/schema.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Ajustes → Dados: o lembrete, exportar e importar o backup.
class BackupSection extends ConsumerWidget {
  const BackupSection({this.synced = false, super.key});

  /// O sync pelo Dropbox está ligado: o lembrete muda (#52).
  final bool synced;

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final name = backupFileName(ref.read(clockProvider)());
    final file = ref.read(brewDataProvider.notifier).file;
    try {
      await ref.read(backupFilesProvider).save(name, encodeBackup(file));
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.backupExported(name))),
      );
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.backupExportError)));
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final ({String name, List<int> bytes})? file;
    try {
      file = await ref.read(backupFilesProvider).pick();
    } on Object {
      if (context.mounted) await _refuse(context, l10n.backupUnreadable);
      return;
    }
    if (file == null || !context.mounted) return;
    final BrewFile incoming;
    try {
      incoming = decodeBackup(file.bytes);
    } on DataFailure catch (failure) {
      if (context.mounted) {
        await _refuse(context, switch (failure.problem) {
          DataProblem.newerVersion => l10n.backupNewerVersion,
          DataProblem.unreadable => l10n.backupUnreadable,
        });
      }
      return;
    }
    // Os dados de agora: se a leitura falhou, não há o que comparar.
    final current = ref.read(brewDataProvider).value;
    final fileName = file.name;
    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _ConfirmImport(
        fileName: fileName,
        synced: synced,
        current: current == null ? null : countData(current),
        incoming: countData(incoming.data),
      ),
    );
    if (!(confirmed ?? false)) return;
    try {
      await ref.read(brewDataProvider.notifier).replaceFile(incoming);
      messenger.showSnackBar(SnackBar(content: Text(l10n.backupImported)));
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.saveError)));
    }
  }

  Future<void> _refuse(BuildContext context, String message) =>
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.backupRefusedTitle),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.l10n.actionOk),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final data = ref.watch(brewDataProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(
            synced ? l10n.backupHintSynced : l10n.backupHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 24),
          leading: const Icon(Icons.download_outlined),
          title: Text(l10n.backupExport),
          subtitle: Text(l10n.backupExportHint),
          // Sem dados lidos não há o que exportar (e importar continua
          // funcionando, para sair desse estado).
          enabled: data != null,
          onTap: data == null ? null : () => _export(context, ref),
        ),
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 24),
          leading: const Icon(Icons.upload_outlined),
          title: Text(l10n.backupImport),
          subtitle: Text(
            synced ? l10n.backupImportHintSynced : l10n.backupImportHint,
          ),
          onTap: () => _import(context, ref),
        ),
      ],
    );
  }
}

/// "Substituir os dados?": o que tem agora e o que vem no arquivo.
class _ConfirmImport extends StatelessWidget {
  const _ConfirmImport({
    required this.fileName,
    required this.synced,
    required this.current,
    required this.incoming,
  });

  final String fileName;

  /// Com o sync ligado, o backup substitui também o Dropbox (#53).
  final bool synced;
  final BrewDataCounts? current;
  final BrewDataCounts incoming;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    const bold = TextStyle(fontWeight: FontWeight.w700);
    TableRow row(String label, int? now, int next) => TableRow(
      children: [
        Text(label),
        Text(now?.toString() ?? '—', textAlign: TextAlign.end),
        Text('$next', textAlign: TextAlign.end, style: bold),
      ],
    );
    return AlertDialog(
      title: Text(l10n.backupConfirmTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Table(
            columnWidths: const {
              0: FlexColumnWidth(),
              1: FixedColumnWidth(72),
              2: FixedColumnWidth(72),
            },
            children: [
              TableRow(
                children: [
                  const SizedBox.shrink(),
                  Text(l10n.backupNow, textAlign: TextAlign.end, style: muted),
                  Text(l10n.backupFile, textAlign: TextAlign.end, style: muted),
                ],
              ),
              row(l10n.beansTitle, current?.beans, incoming.beans),
              row(l10n.grindersTitle, current?.grinders, incoming.grinders),
              row(l10n.shotsTitle, current?.shots, incoming.shots),
              row(l10n.milksTitle, current?.milks, incoming.milks),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            synced
                ? l10n.backupConfirmBodySynced(fileName)
                : l10n.backupConfirmBody(fileName),
            style: muted,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.actionCancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.backupReplace),
        ),
      ],
    );
  }
}
