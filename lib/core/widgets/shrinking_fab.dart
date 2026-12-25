import 'package:material_ui/material_ui.dart';

/// Se o botão flutuante está com o texto (`true`) ou encolhido no círculo
/// com + (#182). A casca (`AdaptiveShell`) cria e muda pela rolagem; fora
/// dela (testes de um widget só), não há escopo e o botão fica com o texto.
class FabScope extends InheritedNotifier<ValueNotifier<bool>> {
  const FabScope({
    required ValueNotifier<bool> extended,
    required super.child,
    super.key,
  }) : super(notifier: extended);

  static bool extendedOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FabScope>()?.notifier?.value ??
      true;
}

/// O botão flutuante de ação das telas (Novo grão, Nova extração...): com
/// o texto no topo da tela, só o + quando ela rola para baixo, para não
/// cobrir o conteúdo. O leitor de tela sempre lê o nome.
class ShrinkingFab extends StatelessWidget {
  const ShrinkingFab({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final extended = FabScope.extendedOf(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: FloatingActionButton.extended(
          // Em tela larga há dois botões flutuantes na tela (lista e
          // detalhe); sem tag, a troca de tela não tenta animá-los como o
          // mesmo botão.
          heroTag: null,
          isExtended: extended,
          onPressed: onPressed,
          icon: const Icon(Icons.add),
          label: Text(label),
        ),
      ),
    );
  }
}
