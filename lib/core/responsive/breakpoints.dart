import 'package:flutter/widgets.dart';

/// Classes de largura de janela (Material 3), como no iShinyDex.
enum WindowSize {
  compact,
  medium,
  expanded;

  /// 840, e não os 600 do Material 3 para o *medium*: é onde o M3 passa de
  /// um painel para dois. Assim o iPad em retrato fica com o layout do
  /// celular, e os painéis lado a lado só aparecem na paisagem.
  static const mediumMin = 840.0;
  static const expandedMin = 1024.0;

  static WindowSize fromWidth(double width) {
    if (width >= expandedMin) return WindowSize.expanded;
    if (width >= mediumMin) return WindowSize.medium;
    return WindowSize.compact;
  }

  static WindowSize of(BuildContext context) =>
      fromWidth(MediaQuery.sizeOf(context).width);

  bool get isCompact => this == WindowSize.compact;
  bool get isExpanded => this == WindowSize.expanded;
}
