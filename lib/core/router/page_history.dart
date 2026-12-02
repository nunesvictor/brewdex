import 'package:brewdex/core/web/browser.dart' as browser;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// O histórico da página no navegador (#51). Cada troca de tela do app entra
/// nele, e o voltar do navegador (ou o gesto de voltar) anda por ele. Fora
/// do navegador ([available] falso: os testes, na VM), não existe.
class PageHistory {
  const PageHistory({required this.available});

  final bool available;

  /// Volta uma entrada, como o voltar do navegador.
  void back() => browser.historyBack();
}

final pageHistoryProvider = Provider<PageHistory>(
  (ref) => const PageHistory(available: kIsWeb),
);

/// Abrir e sair dos formulários sem deixá-los no histórico (#51).
///
/// Um formulário funciona como uma janela por cima da tela: depois de salvar
/// ou fechar, o voltar do navegador não pode reabri-lo. Por isso:
///
/// - quem abre um formulário de dentro do app usa [openInApp], que marca a
///   rota (`extra`) como aberta daqui;
/// - quem sai usa [leave]: se o formulário foi aberto daqui e o destino é a
///   tela de antes, volta no histórico de verdade; senão (o grão novo, que
///   ainda não estava no histórico, ou o formulário aberto por um link),
///   troca a entrada atual pelo destino, sem criar outra (`Router.neglect`).
extension PageHistoryNavigation on BuildContext {
  /// Vai para [location] marcando que veio de dentro do app.
  void openInApp(String location) => go(location, extra: true);

  /// Sai da tela atual para [target]. [openedInApp] diz se ela foi aberta
  /// com [openInApp]; [targetIsPrevious], se [target] é a tela de onde ela
  /// foi aberta.
  void leave(
    WidgetRef ref,
    String target, {
    required bool openedInApp,
    bool targetIsPrevious = true,
  }) {
    final history = ref.read(pageHistoryProvider);
    if (openedInApp && targetIsPrevious && history.available) {
      return history.back();
    }
    Router.neglect(this, () => go(target));
  }
}

/// A rota foi aberta com [PageHistoryNavigation.openInApp].
bool openedInApp(GoRouterState state) => state.extra == true;
