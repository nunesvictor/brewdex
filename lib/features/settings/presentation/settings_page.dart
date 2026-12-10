import 'package:brewdex/core/config/app_version.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/responsive/breakpoints.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/theme/app_theme_mode.dart';
import 'package:brewdex/features/grinders/presentation/grinders_page.dart';
import 'package:brewdex/features/local/local_providers.dart';
import 'package:brewdex/features/local/presentation/backup_section.dart';
import 'package:brewdex/features/milks/presentation/milks_page.dart';
import 'package:brewdex/features/sync/presentation/sync_page.dart';
import 'package:brewdex/features/sync/sync_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// O cadastro aberto ao lado de Ajustes, em tela larga.
enum SettingsPane { grinders, milks }

/// Ajustes. Em tela larga, o cadastro escolhido ([pane]: moedores ou
/// leites) fica ao lado, sem trocar de tela.
class SettingsPage extends StatelessWidget {
  const SettingsPage({this.pane = SettingsPane.grinders, super.key});

  final SettingsPane pane;

  @override
  Widget build(BuildContext context) {
    if (WindowSize.of(context).isCompact) {
      return const _SettingsList(selected: null);
    }
    return Row(
      children: [
        SizedBox(width: 400, child: _SettingsList(selected: pane)),
        const VerticalDivider(width: 1),
        Expanded(
          child: switch (pane) {
            SettingsPane.grinders => const GrindersPane(),
            SettingsPane.milks => const MilksPane(),
          },
        ),
      ],
    );
  }
}

class _SettingsList extends ConsumerWidget {
  const _SettingsList({required this.selected});

  /// Em tela larga, o cadastro aberto ao lado aparece escolhido.
  final SettingsPane? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final data = ref.watch(brewDataProvider).value;
    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
    Widget tile({
      required SettingsPane pane,
      required IconData icon,
      required String title,
      required String? count,
      required String route,
    }) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        selected: selected == pane,
        selectedTileColor: theme.colorScheme.secondaryContainer,
        selectedColor: theme.colorScheme.onSecondaryContainer,
        leading: Icon(icon),
        title: Text(title),
        subtitle: count == null ? null : Text(count),
        // Em tela larga, o cadastro abre ao lado: sem a seta.
        trailing: selected == null ? const Icon(Icons.chevron_right) : null,
        onTap: () => context.go(route),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        children: [
          header(l10n.settingsEquipment),
          tile(
            pane: SettingsPane.grinders,
            icon: Icons.coffee_maker_outlined,
            title: l10n.grindersTitle,
            count: data == null
                ? null
                : l10n.grinderCount(data.grinders.length),
            route: Routes.grinders,
          ),
          tile(
            pane: SettingsPane.milks,
            icon: Icons.water_drop_outlined,
            title: l10n.milksTitle,
            count: data == null ? null : l10n.milkCount(data.milks.length),
            route: Routes.milks,
          ),
          const Divider(indent: 24, endIndent: 24, height: 24),
          header(l10n.settingsAppearance),
          const _ThemeChoice(),
          const Divider(indent: 24, endIndent: 24, height: 24),
          header(l10n.settingsData),
          // Só num build com a App key do Dropbox (#44).
          if (ref.watch(syncAvailableProvider)) const SyncTile(),
          BackupSection(
            synced: ref.watch(
              syncControllerProvider.select((s) => s.connected),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              l10n.appVersion(appVersion),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeChoice extends ConsumerWidget {
  const _ThemeChoice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.themeLabel, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 12),
          SegmentedButton<ThemeMode>(
            // Sem o ✓: com ele, "Automático" quebra a linha no celular; o
            // fundo preenchido já mostra a escolha.
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text(l10n.themeSystem),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text(l10n.themeLight),
              ),
              ButtonSegment(value: ThemeMode.dark, label: Text(l10n.themeDark)),
            ],
            selected: {ref.watch(appThemeModeProvider)},
            onSelectionChanged: (modes) =>
                ref.read(appThemeModeProvider.notifier).select(modes.single),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.themeSystemHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
