import 'dart:async';

import 'package:brewdex/features/sync/sync_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Liga o sync à vida do app: ao abrir, conclui um login que voltou do
/// Dropbox (#44). A #45 acrescenta o sync ao voltar para o app e o aviso de
/// mudanças de outro aparelho.
class SyncLifecycle extends ConsumerStatefulWidget {
  const SyncLifecycle({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SyncLifecycle> createState() => _SyncLifecycleState();
}

class _SyncLifecycleState extends ConsumerState<SyncLifecycle> {
  @override
  void initState() {
    super.initState();
    final controller = ref.read(syncControllerProvider.notifier);
    unawaited(Future.microtask(controller.start));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
