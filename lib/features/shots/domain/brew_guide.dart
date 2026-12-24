import 'package:brewdex/features/shots/domain/shot.dart';

/// Uma etapa do guia do método (#145). O texto fica na tela; aqui, só o
/// que é e quando.
enum GuideStep {
  heatWater,
  heatMachine,
  rinseFilter,
  grind,
  tamp,
  startPump,
  watchScale,
  bloom,
  pourCircles,
  drain,
  pourAll,
  stir,
  steep,
  plunge,
}

/// Uma etapa e a hora dela no cronômetro, em segundos; `null` é antes de
/// começar.
typedef TimedStep = ({GuideStep step, int? at});

/// As etapas de [method], na ordem. As de antes vêm com o cronômetro
/// parado; as outras aparecem na hora. Na prensa, o êmbolo desce no começo
/// do alvo ([target]).
List<TimedStep> brewGuide(
  BrewMethod method, {
  required ({int min, int max}) target,
}) => switch (method) {
  BrewMethod.espresso => const [
    (step: GuideStep.heatMachine, at: null),
    (step: GuideStep.grind, at: null),
    (step: GuideStep.tamp, at: null),
    (step: GuideStep.startPump, at: 0),
    (step: GuideStep.watchScale, at: 8),
  ],
  BrewMethod.pourOver => const [
    (step: GuideStep.heatWater, at: null),
    (step: GuideStep.rinseFilter, at: null),
    (step: GuideStep.grind, at: null),
    (step: GuideStep.bloom, at: 0),
    (step: GuideStep.pourCircles, at: 30),
    (step: GuideStep.drain, at: 90),
  ],
  BrewMethod.frenchPress => [
    (step: GuideStep.heatWater, at: null),
    (step: GuideStep.grind, at: null),
    (step: GuideStep.pourAll, at: 0),
    (step: GuideStep.stir, at: 30),
    (step: GuideStep.steep, at: 45),
    (step: GuideStep.plunge, at: target.min),
  ],
};

/// A etapa da vez aos [seconds]: a última que já chegou na hora. Antes de
/// começar, a primeira com hora.
int currentGuideStep(List<TimedStep> steps, int seconds) {
  var current = steps.indexWhere((s) => s.at != null);
  for (var i = current; i < steps.length; i++) {
    if (steps[i].at! <= seconds) current = i;
  }
  return current;
}

/// O guia aparece sozinho na primeira extração de um método: quando ainda
/// não há nenhuma desse método, em nenhum grão (#145). Nada novo nos dados.
bool isFirstOfMethod(Iterable<Shot> shots, BrewMethod method) =>
    !shots.any((shot) => shot.method == method);

/// A receita de partida do guia, quando o formulário ainda não tem dose ou
/// água: 18 g → 36 g no espresso, 15 g → 250 g no coado, 30 g → 450 g na
/// prensa.
({double dose, double water}) guideRecipe(BrewMethod method) =>
    switch (method) {
      BrewMethod.espresso => (dose: 18, water: 36),
      BrewMethod.pourOver => (dose: 15, water: 250),
      BrewMethod.frenchPress => (dose: 30, water: 450),
    };
