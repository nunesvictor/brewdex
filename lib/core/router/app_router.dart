import 'package:brewdex/features/home/presentation/home_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

abstract final class Routes {
  static const home = '/';
}

/// As rotas do app. Um provider (e não uma variável global) para que cada
/// teste ganhe um router novo, sem herdar a navegação do teste anterior.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [GoRoute(path: Routes.home, builder: (_, _) => const HomePage())],
  );
  ref.onDispose(router.dispose);
  return router;
});
