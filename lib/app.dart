import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/notification_taps.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:brewdex/core/theme/app_theme.dart';
import 'package:brewdex/core/theme/app_theme_mode.dart';
import 'package:brewdex/core/theme/paper_texture.dart';
import 'package:brewdex/features/sync/presentation/sync_lifecycle.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Desliga o retry automático do Riverpod 3: as telas vão ter o próprio
/// "Tentar novamente", e um erro de validação não deve ser repetido.
Duration? noRetry(int retryCount, Object error) => null;

class BrewDexApp extends ConsumerWidget {
  const BrewDexApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'BrewDex',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    // Claro, escuro ou o do aparelho, de Ajustes.
    themeMode: ref.watch(appThemeModeProvider),
    // O idioma do aparelho: português vira pt-BR, o resto inglês.
    supportedLocales: supportedLocales,
    localeListResolutionCallback: (device, _) => resolveLocale(device),
    localizationsDelegates: appLocalizationsDelegates,
    routerConfig: ref.watch(routerProvider),
    builder: (context, child) {
      // Datas e números formatados sem `locale` explícito (`DateFormat`,
      // `NumberFormat`) seguem o idioma da interface.
      Intl.defaultLocale = Localizations.localeOf(context).toString();
      // Na web, o `Title` grava o `<meta name="theme-color">`, que o iPhone
      // usa na faixa da hora (#21). O do MaterialApp usa sempre o tema
      // claro; este, abaixo dele, usa o fundo do tema em uso e é refeito
      // quando o tema muda (Ajustes, ou o aparelho em Automático).
      return Title(
        title: 'BrewDex',
        color: Theme.of(context).colorScheme.surface,
        // O sync pelo Dropbox (#44, #45): ao abrir e ao voltar ao app. A
        // textura de papel (#140) vai por cima de todas as telas.
        // Tocar numa notificação abre a rota dela (#232).
        child: PaperTexture(
          child: SyncLifecycle(child: NotificationTaps(child: child!)),
        ),
      );
    },
  );
}
