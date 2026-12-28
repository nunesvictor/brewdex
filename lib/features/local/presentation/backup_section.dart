import 'package:brewdex/core/clock.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:brewdex/core/widgets/big_button.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
import 'package:brewdex/features/local/domain/backup.dart';
import 'package:brewdex/features/local/domain/brew_file.dart';
import 'package:brewdex/features/local/domain/schema.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/settings/presentation/settings_page.dart';
import 'package:brewdex/features/shots/presentation/recipe_row.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Ajustes → Seus dados: o cartão com exportar e importar o backup, e o
/// lembrete embaixo.
class BackupSection extends ConsumerWidget {
  const BackupSection({
    this.synced = false,
    this.leading = const [],
    super.key,
  });

  /// O sync pelo Dropbox está ligado: o lembrete muda (#52).
  final bool synced;

  /// As linhas antes das do backup, no mesmo cartão: a sincronização (#148).
  final List<Widget> leading;

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final name = backupFileName(ref.read(clockProvider)());
    final file = ref.read(brewDataProvider.notifier).file;
    // De onde sai a folha de compartilhar no iPad (#193): este cartão.
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    try {
      await ref
          .read(backupFilesProvider)
          .save(name, encodeBackup(file), origin: origin);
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
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => ConfirmImport(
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
        SettingsGroup(
          children: [
            ...leading,
            SettingsTile(
              icon: Icons.download_outlined,
              title: l10n.backupExport,
              subtitle: l10n.backupExportHint,
              chevron: false,
              // Sem dados lidos não há o que exportar (e importar continua
              // funcionando, para sair desse estado).
              onTap: data == null ? null : () => _export(context, ref),
            ),
            SettingsTile(
              icon: Icons.upload_outlined,
              title: l10n.backupImport,
              subtitle: synced
                  ? l10n.backupImportHintSynced
                  : l10n.backupImportHint,
              chevron: false,
              onTap: () => _import(context, ref),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            synced ? l10n.backupHintSynced : l10n.backupHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// Antes de trocar os dados (#148): o arquivo, o que ele traz ao lado do
/// que há hoje, o aviso e o botão na cor de alerta.
class ConfirmImport extends StatelessWidget {
  const ConfirmImport({
    required this.fileName,
    required this.synced,
    required this.current,
    required this.incoming,
    super.key,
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
    final scheme = theme.colorScheme;
    RecipeRow row(String label, int? now, int next) => RecipeRow(
      label: label,
      value: '$next',
      detail: now == null ? '' : l10n.backupToday(now),
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: 12,
              children: [
                Icon(
                  Icons.description_outlined,
                  size: 32,
                  color: scheme.onSurfaceVariant,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      MenuLabel(l10n.backupImport),
                      Text(
                        fileName,
                        style: AppFonts.numbers(theme.textTheme.titleLarge),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Column(
                  children: [
                    row(l10n.beansTitle, current?.beans, incoming.beans),
                    row(l10n.shotsTitle, current?.shots, incoming.shots),
                    row(
                      l10n.grindersTitle,
                      current?.grinders,
                      incoming.grinders,
                    ),
                    row(l10n.milksTitle, current?.milks, incoming.milks),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: scheme.error),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  synced
                      ? l10n.backupConfirmBodySynced(fileName)
                      : l10n.backupConfirmBody(fileName),
                ),
              ),
            ),
            const SizedBox(height: 14),
            BigButton(
              label: l10n.backupReplace,
              danger: true,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.actionCancel),
            ),
          ],
        ),
      ),
    );
  }
}
