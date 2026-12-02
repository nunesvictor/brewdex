import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// As trocas de tela que vêm do navegador (#59): o gesto de voltar do
/// iPhone, ou o voltar e o avançar do computador.
///
/// No iPhone, o gesto de deslizar da borda já anima a volta: o iOS mostra
/// uma foto da tela anterior enquanto o dedo desliza. Se o app animasse de
/// novo, a tela de onde se saiu reapareceria por um instante (o flash da
/// #59). Então essas trocas acontecem sem a animação do app; as feitas
/// dentro do app (tocar num grão, a seta ←) continuam animadas.
///
/// O Flutter avisa a troca vinda do navegador pelo
/// `didPushRouteInformation`, antes de o go_router tratá-la: por isso este
/// observador entra antes do router ([install], no `main`) e devolve
/// `false`, deixando o go_router fazer a troca.
class BrowserNavigation with WidgetsBindingObserver {
  BrowserNavigation._();

  static final instance = BrowserNavigation._();

  /// Por quanto tempo depois do aviso as animações que começam são da troca
  /// vinda do navegador.
  static const window = Duration(milliseconds: 500);

  bool _installed = false;
  Timer? _timer;

  /// Uma troca vinda do navegador acabou de acontecer.
  bool get active => _timer?.isActive ?? false;

  /// Passa a observar as trocas. Antes do router, para ver o aviso primeiro.
  void install() {
    if (_installed) return;
    _installed = true;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) {
    _timer?.cancel();
    _timer = Timer(window, () {});
    return Future.value(false);
  }
}

/// As animações de troca de tela do tema, menos as que vêm do navegador
/// (ver [BrowserNavigation]): essas trocam na hora.
class BrowserAwareTransitionsBuilder extends PageTransitionsBuilder {
  const BrowserAwareTransitionsBuilder(this.animated);

  /// A animação de sempre, da plataforma.
  final PageTransitionsBuilder animated;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _BrowserAwareTransition(
    animation: animation,
    secondaryAnimation: secondaryAnimation,
    animated: (context) => animated.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    ),
    child: child,
  );

  /// O tema com cada animação da plataforma envolvida por esta.
  static PageTransitionsTheme theme([
    PageTransitionsTheme base = const PageTransitionsTheme(),
  ]) => PageTransitionsTheme(
    builders: {
      for (final MapEntry(:key, :value) in base.builders.entries)
        key: BrowserAwareTransitionsBuilder(value),
    },
  );
}

/// Decide, a cada animação que começa, se ela vem do navegador: se vier, a
/// tela que sai some na hora e a que fica não se mexe.
class _BrowserAwareTransition extends StatefulWidget {
  const _BrowserAwareTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.animated,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final WidgetBuilder animated;
  final Widget child;

  @override
  State<_BrowserAwareTransition> createState() =>
      _BrowserAwareTransitionState();
}

class _BrowserAwareTransitionState extends State<_BrowserAwareTransition> {
  /// A animação em curso (desta tela ou da de cima) veio do navegador.
  bool _instant = false;

  @override
  void initState() {
    super.initState();
    _instant = BrowserNavigation.instance.active && _moving;
    widget.animation.addStatusListener(_onStatus);
    widget.secondaryAnimation.addStatusListener(_onStatus);
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onStatus);
    widget.secondaryAnimation.removeStatusListener(_onStatus);
    super.dispose();
  }

  bool get _moving =>
      widget.animation.isAnimating || widget.secondaryAnimation.isAnimating;

  void _onStatus(AnimationStatus status) {
    final instant = status.isAnimating
        ? BrowserNavigation.instance.active
        : _instant && _moving;
    if (instant != _instant) setState(() => _instant = instant);
  }

  @override
  Widget build(BuildContext context) {
    if (!_instant) return widget.animated(context);
    // A tela que sai (animação voltando) some na hora; as outras ficam
    // paradas no lugar.
    return Offstage(
      offstage: widget.animation.status == AnimationStatus.reverse,
      child: widget.child,
    );
  }
}
