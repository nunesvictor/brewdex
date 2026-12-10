import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';

/// O alvo de tempo do espresso, em segundos (#78).
const ({int min, int max}) espressoTargetSeconds = (min: 25, max: 32);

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
}

/// Por que veio a dica: ácido ou amargo, e o tempo do espresso (#78).
enum DialInReason { sourFast, sour, bitterSlow, bitter }

typedef DialInAdvice = ({DialInTip tip, DialInReason reason});

/// A dica para a próxima extração a partir de [shot] (#78), ou `null` sem
/// acidez e amargor que digam algo. Uma regra simples, sem IA:
///
/// - **Azedo** (sub-extraído): acidez alta, ou maior que o amargor.
/// - **Amargo** (sobre-extraído): amargor alto, ou maior que a acidez.
/// - **Espresso** (alvo de 25 a 32 s): azedo e rápido → moer mais fino;
///   amargo e lento → mais grosso; no resto, o rendimento.
/// - **Coado:** azedo → mais fino; amargo → mais grosso. Com pó de pacote
///   ([ground]), que não dá para moer: azedo → água mais quente ou mais pó;
///   amargo → mais água.
/// - **Com leite** (#94): sem dica. O leite esconde a acidez e o amargor, e
///   a avaliação é da bebida, não do espresso.
DialInAdvice? dialInAdvice(Shot shot, {required bool ground}) {
  if (shot.drink != null) return null;
  final a = shot.acidity?.index;
  final b = shot.bitterness?.index;
  final high = TasteLevel.high.index;
  final sour = (a == high && b != high) || (a != null && b != null && a > b);
  final bitter = (b == high && a != high) || (a != null && b != null && b > a);
  if (!sour && !bitter) return null;
  if (shot.method == BrewMethod.pourOver) {
    final reason = sour ? DialInReason.sour : DialInReason.bitter;
    final tip = switch ((sour, ground)) {
      (true, true) => DialInTip.hotterOrMoreCoffee,
      (true, false) => DialInTip.grindFiner,
      (false, true) => DialInTip.moreWater,
      (false, false) => DialInTip.grindCoarser,
    };
    return (tip: tip, reason: reason);
  }
  final seconds = shot.timeSeconds ?? 0;
  final fast = seconds < espressoTargetSeconds.min;
  final slow = seconds > espressoTargetSeconds.max;
  if (sour) {
    return fast
        // Pó de pacote não muda de moagem: a dose segura o fluxo (#85).
        ? (
            tip: ground ? DialInTip.moreDose : DialInTip.grindFiner,
            reason: DialInReason.sourFast,
          )
        : (tip: DialInTip.moreYield, reason: DialInReason.sour);
  }
  return slow
      ? (
          tip: ground ? DialInTip.lessDose : DialInTip.grindCoarser,
          reason: DialInReason.bitterSlow,
        )
      : (tip: DialInTip.lessYield, reason: DialInReason.bitter);
}
