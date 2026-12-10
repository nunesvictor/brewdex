import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/local/domain/backup.dart';
import 'package:brewdex/features/sync/domain/sync_problem.dart';
import 'package:brewdex/features/sync/sync_providers.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// A linha de estado do sync: em Ajustes e na tela de Sincronização.
String syncStatus(AppLocalizations l10n, SyncState state, DateTime now) =>
    switch (state.phase) {
      SyncPhase.off => l10n.syncOff,
      SyncPhase.syncing => l10n.syncSyncing,
      SyncPhase.offline => l10n.syncOffline,
      SyncPhase.error => l10n.syncFailed,
      SyncPhase.idle => switch (state.lastSync) {
        final at? => l10n.syncDone(syncWhen(l10n, at, now)),
        null => l10n.syncConnected,
      },
    };

/// Quando foi o último sync: "agora há pouco", "há 5 min", "hoje às 9:05"
/// ou "28/11 às 9:05" (na hora do aparelho).
String syncWhen(AppLocalizations l10n, DateTime at, DateTime now) {
  final local = at.toLocal();
  final ago = now.difference(local);
  if (ago.inMinutes < 1) return l10n.syncJustNow;
  if (ago.inMinutes < 60) return l10n.syncMinutesAgo(ago.inMinutes);
  final time = DateFormat.Hm(l10n.localeName).format(local);
  if (DateUtils.isSameDay(local, now)) return l10n.syncTodayAt(time);
  return l10n.syncDateAt(DateFormat.Md(l10n.localeName).format(local), time);
}

/// O que dizer quando o sync não andou.
String syncProblemText(AppLocalizations l10n, SyncProblem problem) =>
    switch (problem.kind) {
      SyncProblemKind.accessExpired => l10n.syncErrorAccessExpired,
      SyncProblemKind.offline => l10n.syncErrorOffline,
      SyncProblemKind.loginRefused => switch (problem.detail) {
        final reason? when reason.isNotEmpty =>
          l10n.syncErrorLoginRefusedBecause(reason),
        _ => l10n.syncErrorLoginRefused,
      },
      SyncProblemKind.loginElsewhere => l10n.syncErrorLoginElsewhere,
      SyncProblemKind.newerData => l10n.syncErrorNewerData,
      SyncProblemKind.unreadableData => l10n.syncErrorUnreadableData,
      SyncProblemKind.failed => l10n.syncErrorFailed(problem.detail ?? ''),
    };

/// "3 grãos · 1 moedor · 42 extrações · 2 leites", na escolha da primeira conexão.
String syncCounts(AppLocalizations l10n, BrewDataCounts counts) => [
  l10n.syncCountBeans(counts.beans),
  l10n.syncCountGrinders(counts.grinders),
  l10n.syncCountShots(counts.shots),
  // Os leites (v0.7) só quando há: quem não faz bebida com leite não vê.
  if (counts.milks > 0) l10n.syncCountMilks(counts.milks),
].join(' · ');
