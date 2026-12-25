import 'package:brewdex/core/responsive/adaptive_shell.dart';
import 'package:brewdex/core/router/page_history.dart';
import 'package:brewdex/features/beans/presentation/archived_beans_page.dart';
import 'package:brewdex/features/beans/presentation/bean_detail_page.dart';
import 'package:brewdex/features/beans/presentation/bean_form_page.dart';
import 'package:brewdex/features/beans/presentation/beans_page.dart';
import 'package:brewdex/features/grinders/presentation/grinders_page.dart';
import 'package:brewdex/features/milks/presentation/milks_page.dart';
import 'package:brewdex/features/settings/presentation/settings_page.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/presentation/shot_compare_page.dart';
import 'package:brewdex/features/shots/presentation/shot_detail_page.dart';
import 'package:brewdex/features/shots/presentation/shot_form_page.dart';
import 'package:brewdex/features/shots/presentation/shot_tasting_page.dart';
import 'package:brewdex/features/sync/presentation/sync_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

abstract final class Routes {
  /// Grãos, a tela inicial.
  static const home = '/';
  static const newBean = '/beans/new';

  /// Um novo pacote do grão [beanId] (#106).
  static String newPackOf(String beanId) =>
      Uri(path: newBean, queryParameters: {'from': beanId}).toString();
  static const archivedBeans = '/beans/archived';
  static String bean(String id) => '/beans/$id';
  static String editBean(String id) => '/beans/$id/edit';

  /// Nova extração no [method] (o espresso, sem ele); com [from], começa
  /// pela receita dessa extração, no método dela (o Repetir da referência).
  static String newShot(String beanId, {String? from, BrewMethod? method}) {
    final query = {'from': ?from, 'method': ?method?.name};
    return Uri(
      path: '/beans/$beanId/shots/new',
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  /// O detalhe da extração (#87).
  static String shot(String beanId, String shotId) =>
      '/beans/$beanId/shots/$shotId';

  static String editShot(String beanId, String shotId) =>
      '/beans/$beanId/shots/$shotId/edit';

  /// Duas extrações do grão lado a lado (#95).
  static String compareShots(String beanId, String shotId, String otherId) =>
      '/beans/$beanId/shots/$shotId/compare/$otherId';

  /// A avaliação da extração, depois de tomar (#88).
  static String tasteShot(String beanId, String shotId) =>
      '/beans/$beanId/shots/$shotId/taste';

  static const settings = '/settings';

  /// Ajustes → Moedores.
  static const grinders = '$settings/grinders';
  static const milks = '$settings/milks';

  /// Ajustes → Sincronização (#44).
  static const sync = '$settings/sync';
}

/// O navegador de cima, por cima das abas: os formulários abrem nele, em
/// tela cheia, sem a barra de navegação.
final _rootKey = GlobalKey<NavigatorState>();

/// As rotas do app. Um provider (e não uma variável global) para que cada
/// teste ganhe um router novo, sem herdar a navegação do teste anterior.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: _rootKey,
    routes: [
      // Uma aba por ramo, cada uma com a própria pilha de telas.
      StatefulShellRoute.indexedStack(
        builder: (_, state, shell) => AdaptiveShell(
          navigationShell: shell,
          location: state.uri.toString(),
        ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (_, _) => const BeansPage(),
                routes: [
                  GoRoute(
                    path: 'beans/new',
                    parentNavigatorKey: _rootKey,
                    builder: (_, state) => BeanFormPage(
                      fromBeanId: state.uri.queryParameters['from'],
                      openedInApp: openedInApp(state),
                    ),
                  ),
                  GoRoute(
                    path: 'beans/archived',
                    builder: (_, _) => const ArchivedBeansPage(),
                  ),
                  GoRoute(
                    path: 'beans/:id',
                    builder: (_, state) => BeanDetailPage(
                      beanId: state.pathParameters['id']!,
                      openedInApp: openedInApp(state),
                    ),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: _rootKey,
                        builder: (_, state) => BeanFormPage(
                          beanId: state.pathParameters['id'],
                          openedInApp: openedInApp(state),
                        ),
                      ),
                      GoRoute(
                        path: 'shots/new',
                        parentNavigatorKey: _rootKey,
                        builder: (_, state) => ShotFormPage(
                          beanId: state.pathParameters['id']!,
                          fromShotId: state.uri.queryParameters['from'],
                          method: BrewMethod.values
                              .asNameMap()[state.uri.queryParameters['method']],
                          openedInApp: openedInApp(state),
                        ),
                      ),
                      GoRoute(
                        path: 'shots/:shotId/edit',
                        parentNavigatorKey: _rootKey,
                        builder: (_, state) => ShotFormPage(
                          beanId: state.pathParameters['id']!,
                          shotId: state.pathParameters['shotId'],
                          openedInApp: openedInApp(state),
                        ),
                      ),
                      // Depois de shots/new, que senão viraria um id.
                      GoRoute(
                        path: 'shots/:shotId',
                        builder: (_, state) => ShotDetailPage(
                          beanId: state.pathParameters['id']!,
                          shotId: state.pathParameters['shotId']!,
                          openedInApp: openedInApp(state),
                        ),
                        routes: [
                          // Filha do detalhe: voltar leva a ele.
                          GoRoute(
                            path: 'compare/:otherId',
                            builder: (_, state) => ShotComparePage(
                              beanId: state.pathParameters['id']!,
                              shotId: state.pathParameters['shotId']!,
                              otherId: state.pathParameters['otherId']!,
                              openedInApp: openedInApp(state),
                            ),
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'shots/:shotId/taste',
                        parentNavigatorKey: _rootKey,
                        builder: (_, state) => ShotTastingPage(
                          beanId: state.pathParameters['id']!,
                          shotId: state.pathParameters['shotId']!,
                          openedInApp: openedInApp(state),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
                  GoRoute(path: 'milks', builder: (_, _) => const MilksPage()),
                  GoRoute(path: 'sync', builder: (_, _) => const SyncPage()),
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
