import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';

/// Em que ponto o grão está (#31). As faixas são de espresso e foram
/// aprovadas na v0.2.0: a data de torra manda; sem ela, conta a abertura.
enum Freshness {
  /// Torrado há menos de 7 dias: ainda soltando gás.
  resting,

  /// De 7 a 35 dias da torra: o melhor momento.
  peak,

  /// Aberto há até 21 dias (sem data de torra).
  openedRecently,

  /// Aberto há 22 a 35 dias (sem data de torra).
  finishSoon,

  /// Mais de 35 dias da torra ou da abertura.
  past,
}

/// O frescor de [bean] em [today], ou `null`: arquivado (o pacote acabou)
/// ou sem nenhuma das duas datas.
Freshness? freshnessOf(Bean bean, DateTime today) {
  if (bean.archived) return null;
  if (bean.ground) return _groundFreshness(bean, today);
  if (bean.roastDate case final date?) {
    final days = daysSince(date, today);
    if (days < 7) return Freshness.resting;
    if (days <= 35) return Freshness.peak;
    return Freshness.past;
  }
  if (bean.openedDate case final date?) {
    final days = daysSince(date, today);
    if (days <= 21) return Freshness.openedRecently;
    if (days <= 35) return Freshness.finishSoon;
    return Freshness.past;
  }
  return null;
}

/// O pó (#64): depois de moído, o café perde o aroma em poucos dias. A
/// abertura manda mais que a torra: aberto até 7 dias, aberto há pouco; até
/// 14, acabe logo; depois, passando do ponto. Só com a data de torra: até 30
/// dias no auge, depois passando do ponto.
Freshness? _groundFreshness(Bean bean, DateTime today) {
  if (bean.openedDate case final date?) {
    final days = daysSince(date, today);
    if (days <= 7) return Freshness.openedRecently;
    if (days <= 14) return Freshness.finishSoon;
    return Freshness.past;
  }
  if (bean.roastDate case final date?) {
    return daysSince(date, today) <= 30 ? Freshness.peak : Freshness.past;
  }
  return null;
}
