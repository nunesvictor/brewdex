import 'package:brewdex/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Roda uma ação que grava. Se a gravação falhar, avisa embaixo da tela (os
/// dados voltam sozinhos ao que estavam) e devolve `false`.
Future<bool> runSave(
  BuildContext context,
  Future<void> Function() action,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = context.l10n.saveError;
  try {
    await action();
    return true;
  } on Object {
    messenger.showSnackBar(SnackBar(content: Text(message)));
    return false;
  }
}
