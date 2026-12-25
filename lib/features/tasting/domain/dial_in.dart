import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';

/// O alvo de tempo do espresso, em segundos (#78), pelo estilo (#131).
({int min, int max}) espressoTargetSeconds(EspressoStyle style) =>
    switch (style) {
      EspressoStyle.ristretto => (min: 20, max: 30),
      EspressoStyle.normal => (min: 25, max: 32),
      EspressoStyle.lungo => (min: 30, max: 45),
    };

/// O alvo de proporção do espresso pelo estilo (#131): 1:1 a 1:1,5 no
/// ristretto, 1:1,8 a 1:2,5 no normal e 1:2,5 a 1:3 no lungo.
({double min, double max}) espressoTargetRatio(EspressoStyle style) =>
    switch (style) {
      EspressoStyle.ristretto => (min: 1.0, max: 1.5),
      EspressoStyle.normal => (min: 1.8, max: 2.5),
      EspressoStyle.lungo => (min: 2.5, max: 3.0),
    };

/// O alvo de tempo total do coado, em segundos (#143): 2:30 a 4:00.
const ({int min, int max}) pourOverTargetSeconds = (min: 150, max: 240);

/// O alvo do tempo de infusão da prensa, em segundos (#138): 4 a 5 min.
const ({int min, int max}) frenchPressTargetSeconds = (min: 240, max: 300);

/// O alvo de tempo do coado ou da prensa.
({int min, int max}) brewTargetSeconds(BrewMethod method) =>
    method == BrewMethod.frenchPress
    ? frenchPressTargetSeconds
    : pourOverTargetSeconds;

/// A faixa de temperatura da água (v1.0.1): 90 a 96 °C no espresso; 92 a
/// 96 °C no coado e na prensa, que pedem a água mais quente.
({int min, int max}) targetTemperature(BrewMethod method) =>
    method.brewed ? (min: 92, max: 96) : (min: 90, max: 96);

/// A faixa de proporção do coado e da prensa (v1.0.1): um ponto em volta
/// da de partida, 1:15 a 1:17 no coado e 1:14 a 1:16 na prensa.
({double min, double max}) brewTargetRatio(BrewMethod method) =>
    (min: startRatio(method) - 1.0, max: startRatio(method) + 1.0);

/// O alvo de tempo de uma extração: o do estilo no espresso, o do método
/// no coado e na prensa.
({int min, int max}) targetSeconds(BrewMethod method, EspressoStyle style) =>
    method.brewed ? brewTargetSeconds(method) : espressoTargetSeconds(style);

/// O carimbo do espresso (#143): como ficou em relação ao alvo do estilo.
enum ShotStamp {
  /// No tempo e na proporção do estilo.
  onTarget,

  /// Antes do tempo do estilo.
  fast,

  /// Depois do tempo do estilo.
  slow,

  /// No tempo, mas com menos bebida que a proporção do estilo (#185).
  short,

  /// No tempo, mas com mais bebida que a proporção do estilo (#185).
  long,
}

/// O carimbo de um espresso de [seconds] e proporção [ratio] (1:[ratio]) no
/// [style]: o tempo manda; no tempo, a proporção diz se é do estilo e, se
/// não for, para que lado errou.
ShotStamp espressoStamp({
  required int seconds,
  required double ratio,
  required EspressoStyle style,
}) {
  final time = espressoTargetSeconds(style);
  final target = espressoTargetRatio(style);
  if (seconds < time.min) return ShotStamp.fast;
  if (seconds > time.max) return ShotStamp.slow;
  // Arredonda como na tela (1:2,5 é 1:2,5), para o carimbo concordar.
  final shown = (ratio * 10).round() / 10;
  if (shown < target.min) return ShotStamp.short;
  if (shown > target.max) return ShotStamp.long;
  return ShotStamp.onTarget;
}

/// O carimbo de uma extração salva (#144): o espresso pelo tempo e pela
/// proporção do estilo; o coado e a prensa só pelo tempo. Sem tempo, sem
/// carimbo.
ShotStamp? shotStamp(Shot shot) {
  final seconds = shot.timeSeconds;
  if (seconds == null) return null;
  if (shot.method == BrewMethod.espresso) {
    return espressoStamp(
      seconds: seconds,
      ratio: shot.ratio,
      style: shot.espressoStyle,
    );
  }
  final target = brewTargetSeconds(shot.method);
  if (seconds < target.min) return ShotStamp.fast;
  if (seconds > target.max) return ShotStamp.slow;
  return ShotStamp.onTarget;
}

/// O que mudar na próxima extração (#78).
enum DialInTip {
  /// Mais fino: a extração ficou curta (ácido e rápido).
  grindFiner,

  /// Mais grosso: a extração passou do ponto (amargo e lento).
  grindCoarser,

  /// Um pouco mais de rendimento (espresso): ácido, sem estar rápido.
  moreYield,

  /// Um pouco menos de rendimento (espresso): amargo, sem estar lento.
  lessYield,

  /// Pó de pacote ácido: água mais quente ou um pouco mais de pó.
  hotterOrMoreCoffee,

  /// Pó de pacote amargo: um pouco mais de água.
  moreWater,

  /// Espresso com pó de pacote, ácido e rápido: mais dose segura o fluxo
  /// (#85).
  moreDose,

  /// Espresso com pó de pacote, amargo e lento: menos dose (#85).
  lessDose,

  /// Prensa ácida, com a infusão curta: mais tempo (#138).
  longerSteep,

  /// Prensa amarga, com a infusão longa: menos tempo (#138).
  shorterSteep,
}

/// Por que veio a dica: ácido ou amargo, e o tempo do espresso (#78). No
/// espresso, "AtRatio" quer dizer que a proporção já chegou no alvo do
/// estilo (#131), e mexer no rendimento o tiraria do estilo.
enum DialInReason {
  sourFast,
  sour,
  sourAtRatio,
  bitterSlow,
  bitter,
  bitterAtRatio,
}

typedef DialInAdvice = ({DialInTip tip, DialInReason reason});

/// A bebida deixa sentir o espresso, e a dica vale (#132): só o espresso,
/// ou com água pura.
bool keepsDialIn(Drink? drink) => switch (drink) {
  null || Drink.americano || Drink.longBlack || Drink.icedAmericano => true,
  _ => false,
};

/// A dica para a próxima extração a partir de [shot] (#78), ou `null` sem
/// acidez e amargor que digam algo. Uma regra simples, sem IA:
///
/// - **Azedo** (sub-extraído): acidez alta, ou maior que o amargor.
/// - **Amargo** (sobre-extraído): amargor alto, ou maior que a acidez.
/// - **Espresso** (alvo de tempo e de proporção pelo estilo, #131): azedo
///   e rápido → moer mais fino; amargo e lento → mais grosso. No resto, o
///   rendimento, até a proporção chegar no alvo do estilo; dali em diante,
///   a moagem (ou a dose, no pó de pacote).
/// - **Coado:** azedo → mais fino; amargo → mais grosso. Com pó de pacote
///   ([ground]), que não dá para moer: azedo → água mais quente ou mais pó;
///   amargo → mais água.
/// - **Prensa** (#138): o tempo de infusão vem primeiro. Azedo e curta
///   (menos de 4 min) → mais tempo; amargo e longa (mais de 5 min) → menos
///   tempo. No tempo, ou sem tempo, como o coado.
/// - **Com leite** (#94): sem dica. O leite esconde a acidez e o amargor, e
///   a avaliação é da bebida, não do espresso. Com água (#132), a dica
///   continua, porque a água só dilui; no espresso tônica, não, porque a
///   tônica é amarga e doce e mascara o espresso.
DialInAdvice? dialInAdvice(Shot shot, {required bool ground}) {
  if (!keepsDialIn(shot.drink)) return null;
  final a = shot.acidity?.index;
  final b = shot.bitterness?.index;
  final high = TasteLevel.high.index;
  final sour = (a == high && b != high) || (a != null && b != null && a > b);
  final bitter = (b == high && a != high) || (a != null && b != null && b > a);
  if (!sour && !bitter) return null;
  if (shot.method.brewed) {
    final reason = sour ? DialInReason.sour : DialInReason.bitter;
    if (shot.method == BrewMethod.frenchPress) {
      final seconds = shot.timeSeconds;
      const target = frenchPressTargetSeconds;
      if (sour && seconds != null && seconds < target.min) {
        return (tip: DialInTip.longerSteep, reason: DialInReason.sourFast);
      }
      if (bitter && seconds != null && seconds > target.max) {
        return (tip: DialInTip.shorterSteep, reason: DialInReason.bitterSlow);
      }
    }
    final tip = switch ((sour, ground)) {
      (true, true) => DialInTip.hotterOrMoreCoffee,
      (true, false) => DialInTip.grindFiner,
      (false, true) => DialInTip.moreWater,
      (false, false) => DialInTip.grindCoarser,
    };
    return (tip: tip, reason: reason);
  }
  final style = shot.espressoStyle;
  final seconds = shot.timeSeconds ?? 0;
  final time = espressoTargetSeconds(style);
  final ratio = espressoTargetRatio(style);
  final fast = seconds < time.min;
  final slow = seconds > time.max;
  // Pó de pacote não muda de moagem: a dose segura o fluxo (#85).
  if (sour) {
    if (fast || shot.ratio >= ratio.min) {
      return (
        tip: ground ? DialInTip.moreDose : DialInTip.grindFiner,
        reason: fast ? DialInReason.sourFast : DialInReason.sourAtRatio,
      );
    }
    return (tip: DialInTip.moreYield, reason: DialInReason.sour);
  }
  if (slow || shot.ratio <= ratio.max) {
    return (
      tip: ground ? DialInTip.lessDose : DialInTip.grindCoarser,
      reason: slow ? DialInReason.bitterSlow : DialInReason.bitterAtRatio,
    );
  }
  return (tip: DialInTip.lessYield, reason: DialInReason.bitter);
}
