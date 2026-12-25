import 'package:brewdex/core/config/app_version.dart';
import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/responsive/breakpoints.dart';
import 'package:brewdex/core/responsive/floating_bar.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/theme/app_palette.dart';
import 'package:brewdex/core/theme/app_theme_mode.dart';
import 'package:brewdex/core/widgets/bean_icon.dart';
import 'package:brewdex/core/widgets/menu_label.dart';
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
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: MenuLabel(text),
    );
    Widget tile({
      required SettingsPane pane,
      required IconData icon,
      required String title,
      required String? count,
      required String route,
    }) => SettingsTile(
      icon: icon,
      title: title,
      subtitle: count,
      selected: selected == pane,
      // Em tela larga, o cadastro abre ao lado: sem a seta.
      chevron: selected == null,
      onTap: () => context.go(route),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 0, 16, listBottom(context)),
        children: [
          header(l10n.settingsBrewing),
          SettingsGroup(
            children: [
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
            ],
          ),
          header(l10n.settingsAppearance),
          const _ThemeChoice(),
          header(l10n.settingsData),
          // A sincronização (só num build com a App key do Dropbox, #44) e o
          // backup no mesmo cartão (#148).
          BackupSection(
            synced: ref.watch(
              syncControllerProvider.select((s) => s.connected),
            ),
            leading: [if (ref.watch(syncAvailableProvider)) const SyncTile()],
          ),
          const SizedBox(height: 24),
          // No pé, o grão e a versão.
          Column(
            spacing: 6,
            children: [
              BeanIcon(
                size: 22,
                filled: true,
                color: theme.colorScheme.primary,
              ),
              Text(
                l10n.appVersion(appVersion),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Um cartão de Ajustes: as linhas, separadas por um fio (#148).
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const Divider(height: 1, indent: 68, endIndent: 16),
          child,
        ],
      ],
    ),
  );
}

/// Uma linha de Ajustes: o ícone num quadrado, o título, o que tem e a seta.
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.selected = false,
    this.chevron = true,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final bool chevron;

  /// Sem ele, a linha aparece apagada.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(14, 4, 12, 4),
      selected: selected,
      selectedTileColor: scheme.secondaryContainer,
      selectedColor: scheme.onSecondaryContainer,
      enabled: onTap != null,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: scheme.onSecondaryContainer),
      ),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: chevron ? const Icon(Icons.chevron_right) : null,
      onTap: onTap,
    );
  }
}

/// O tema por três miniaturas (#148): Automático, Claro e Escuro.
class _ThemeChoice extends ConsumerWidget {
  const _ThemeChoice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final current = ref.watch(appThemeModeProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: 10,
          children: [
            for (final (mode, label) in [
              (ThemeMode.system, l10n.themeSystem),
              (ThemeMode.light, l10n.themeLight),
              (ThemeMode.dark, l10n.themeDark),
            ])
              Expanded(
                child: ThemeSwatch(
                  mode: mode,
                  label: label,
                  selected: mode == current,
                  onTap: () =>
                      ref.read(appThemeModeProvider.notifier).select(mode),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l10n.themeSystemHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Uma miniatura de tema: um pedaço de tela clara, escura ou metade de cada
/// (o automático), com o nome embaixo. A escolhida tem a borda grossa.
class ThemeSwatch extends StatelessWidget {
  const ThemeSwatch({
    required this.mode,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final ThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // As cores dos dois temas da paleta do app: a miniatura mostra também o
    // tema que não está em uso.
    final light = AppPalette.cafeteria.light;
    final dark = AppPalette.cafeteria.dark;
    Widget screen(PaletteColors palette) => ColoredBox(
      color: palette.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 5,
          children: [
            for (final (width, alpha) in [(.7, 1.0), (1.0, .45), (.5, .45)])
              FractionallySizedBox(
                widthFactor: width,
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: palette.onSurface.withValues(alpha: alpha),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
            child: Column(
              spacing: 6,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    height: 44,
                    child: switch (mode) {
                      ThemeMode.light => screen(light),
                      ThemeMode.dark => screen(dark),
                      // O automático: metade de cada.
                      ThemeMode.system => Row(
                        children: [
                          Expanded(child: screen(light)),
                          Expanded(child: screen(dark)),
                        ],
                      ),
                    },
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
