import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';

/// Em que ponto o grão está (#31). As faixas são de espresso e foram
/// aprovadas na v0.2.0: a data de torra manda; sem ela, ou depois do auge
/// (#112), conta a abertura.
enum Freshness {
  /// Torrado há menos de 7 dias: ainda soltando gás.
  resting,

  /// De 7 a 35 dias da torra: o melhor momento.
  peak,

  /// Aberto há até 21 dias, sem data de torra ou depois do auge (#112).
  openedRecently,

  /// Aberto há 22 a 35 dias, sem data de torra ou depois do auge (#112).
  finishSoon,

  /// Mais de 35 dias da torra (sem abertura recente) ou da abertura; mais de
  /// 90 dias da torra.
  past,
}

/// O frescor de [bean] em [today], ou `null`: arquivado (o pacote acabou)
/// ou sem nenhuma das duas datas.
///
/// Até 35 dias da torra, vale a torra. Depois do auge, um pacote fechado
/// ainda está bom: com a abertura, quem manda passa a ser ela, até 90 dias
/// de torra (#112).
Freshness? freshnessOf(Bean bean, DateTime today) {
  if (bean.archived) return null;
  if (bean.ground) return _groundFreshness(bean, today);
  final opened = switch (bean.openedDate) {
    final date? => _byOpening(daysSince(date, today)),
    null => null,
  };
  if (bean.roastDate case final date?) {
    final days = daysSince(date, today);
    if (days < 7) return Freshness.resting;
    if (days <= 35) return Freshness.peak;
    if (days <= _sealedRoastDays) return opened ?? Freshness.past;
    return Freshness.past;
  }
  return opened;
}

/// Até quantos dias de torra um pacote aberto há pouco ainda conta pela
/// abertura (#112): passados 3 meses, está passado do ponto mesmo fechado.
const _sealedRoastDays = 90;

/// As faixas da abertura (#31, #64): até `recent` dias, aberto há pouco;
/// até `finish`, acabe logo; depois, passando do ponto. No pó, bem menos.
({int recent, int finish}) openedDays(Bean bean) =>
    bean.ground ? (recent: 7, finish: 14) : (recent: 21, finish: 35);

/// O frescor pela abertura (#31): aberto há até 21 dias, há pouco; até 35,
/// acabe logo; depois, passando do ponto.
Freshness _byOpening(int days) =>
    _inOpenedBands(days, (recent: 21, finish: 35));

Freshness _inOpenedBands(int days, ({int recent, int finish}) bands) {
  if (days <= bands.recent) return Freshness.openedRecently;
  if (days <= bands.finish) return Freshness.finishSoon;
  return Freshness.past;
}

/// O pó (#64): depois de moído, o café perde o aroma em poucos dias. A
/// abertura manda mais que a torra: aberto até 7 dias, aberto há pouco; até
/// 14, acabe logo; depois, passando do ponto. Só com a data de torra: até 30
/// dias no auge, depois passando do ponto.
Freshness? _groundFreshness(Bean bean, DateTime today) {
  if (bean.openedDate case final date?) {
    return _inOpenedBands(daysSince(date, today), openedDays(bean));
  }
  if (bean.roastDate case final date?) {
    return daysSince(date, today) <= 30 ? Freshness.peak : Freshness.past;
  }
  return null;
}

/// A faixa do auge em dias da torra, para a curva do detalhe (#146): de 7 a
/// 35 no grão; no pó, do dia da torra até 30 (ele não descansa).
({int start, int end}) peakDays(Bean bean) =>
    bean.ground ? (start: 0, end: 30) : (start: 7, end: 35);

/// Até onde vai a régua da curva, em dias: 60, ou mais se o grão já passou
/// disso (de 10 em 10, até 120).
int curveEnd(int days) => ((days + 5) / 10).ceil().clamp(6, 12) * 10;
