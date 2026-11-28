import 'package:brewdex/core/responsive/adaptive_shell.dart';
import 'package:brewdex/features/grinders/presentation/grinders_page.dart';
import 'package:brewdex/features/home/presentation/home_page.dart';
import 'package:brewdex/features/settings/presentation/settings_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

abstract final class Routes {
  static const home = '/';
  static const settings = '/settings';

  /// Ajustes → Moedores.
  static const grinders = '$settings/grinders';
}

/// As rotas do app. Um provider (e não uma variável global) para que cada
/// teste ganhe um router novo, sem herdar a navegação do teste anterior.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      // Uma aba por ramo, cada uma com a própria pilha de telas.
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AdaptiveShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.home, builder: (_, _) => const HomePage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.settings,
                builder: (_, _) => const SettingsPage(),
                routes: [
                  GoRoute(
                    path: 'grinders',
                    builder: (_, _) => const GrindersPage(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
