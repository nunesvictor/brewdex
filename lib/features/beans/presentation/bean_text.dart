import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:brewdex/features/beans/presentation/process_label.dart';
import 'package:intl/intl.dart';

/// A linha curta do cartão: "Natural · torrado há 8 dias". Sem data de
/// torra, a idade vem da abertura ("aberto há 5 dias", #30); com as duas,
/// só a de torra, a mais informativa. Sem processo ou sem datas, só a parte
/// que existe.
String beanSummary(AppLocalizations l10n, Bean bean, DateTime today) => [
  // Pacote de pó: a primeira coisa a saber dele (#64).
  if (bean.ground) l10n.beanGround,
  if (bean.process case final process?) process.label(l10n),
  if (bean.roastDate case final date?)
    l10n.roastedDaysAgo(daysSince(date, today))
  else if (bean.openedDate case final date?)
    l10n.openedDaysAgo(daysSince(date, today)),
].join(' · ');

/// A data no formato do idioma (20/11/2026 em pt, 11/20/2026 em en).
String formatDate(AppLocalizations l10n, DateTime date) =>
    DateFormat.yMd(l10n.localeName).format(date);

/// O dia e o mês, no formato do idioma (20/11 em pt, 11/20 em en).
String formatDayMonth(AppLocalizations l10n, DateTime date) =>
    DateFormat.Md(l10n.localeName).format(date);
