import 'dart:async';

import 'package:brewdex/core/alert_notifications.dart';
import 'package:brewdex/core/router/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Um toque numa notificação com rota a abre (#232): o lembrete de avaliar
/// leva à avaliação da extração, também quando abre o app do zero.
class NotificationTaps extends ConsumerStatefulWidget {
  const NotificationTaps({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<NotificationTaps> createState() => _NotificationTapsState();
}

class _NotificationTapsState extends ConsumerState<NotificationTaps> {
  @override
  void initState() {
    super.initState();
    final router = ref.read(routerProvider);
    unawaited(
      ref
          .read(alertNotificationsProvider)
          .listenTaps((route) => router.go(route, extra: true)),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
