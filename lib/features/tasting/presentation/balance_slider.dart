import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/widgets/coffee_art.dart';
import 'package:brewdex/features/tasting/domain/balance.dart';
import 'package:material_ui/material_ui.dart';

/// O nome do ponto do equilíbrio (#144): "Muito ácido", "Equilibrado".
String balanceLabel(AppLocalizations l10n, Balance balance) =>
    switch (balance) {
      Balance.verySour => l10n.balanceVerySour,
      Balance.sour => l10n.balanceSour,
      Balance.even => l10n.balanceEven,
      Balance.bitter => l10n.balanceBitter,
      Balance.veryBitter => l10n.balanceVeryBitter,
    };

/// O deslizador ácido · equilibrado · amargo (#144): cinco pontos numa
/// linha, com um grão de café marcando o escolhido. Toca-se num ponto ou
/// arrasta-se o grão. Sem escolha, só os pontos.
class BalanceSlider extends StatelessWidget {
  const BalanceSlider({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final Balance? value;

  /// Sem ele, só mostra (o detalhe da extração, #147).
  final ValueChanged<Balance>? onChanged;

  static const double _bean = 30;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final value = this.value;
    final last = Balance.values.length - 1;
    final index = value?.index;
    return Semantics(
      label: l10n.balanceTitle,
      container: true,
      value: value == null ? null : balanceLabel(l10n, value),
      slider: onChanged != null,
      // Sem ponto, sem valor: o primeiro passo cai perto do meio.
      increasedValue: index == null
          ? null
          : balanceLabel(l10n, Balance.values[(index + 1).clamp(0, last)]),
      decreasedValue: index == null
          ? null
          : balanceLabel(l10n, Balance.values[(index - 1).clamp(0, last)]),
      onIncrease: onChanged == null
          ? null
          : () => onChanged!(Balance.values[((index ?? 1) + 1).clamp(0, last)]),
      onDecrease: onChanged == null
          ? null
          : () => onChanged!(Balance.values[((index ?? 3) - 1).clamp(0, last)]),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              // Os pontos ficam entre as bordas, meio grão para dentro.
              final width = constraints.maxWidth - _bean;
              double xOf(int i) => _bean / 2 + width * i / last;
              void pick(Offset local) => onChanged?.call(
                Balance.values[((local.dx - _bean / 2) / width * last)
                    .round()
                    .clamp(0, last)],
              );
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => pick(details.localPosition),
                onHorizontalDragUpdate: (details) =>
                    pick(details.localPosition),
                child: SizedBox(
                  height: 44,
                  child: Stack(
                    children: [
                      Positioned(
                        left: _bean / 2,
                        right: _bean / 2,
                        top: 21,
                        child: Container(
                          height: 2,
                          color: scheme.outlineVariant,
                        ),
                      ),
                      for (var i = 0; i <= last; i++)
                        Positioned(
                          left: xOf(i) - 4,
                          top: 18,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: scheme.outlineVariant,
                            ),
                          ),
                        ),
                      if (index != null)
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 150),
                          left: xOf(index) - _bean / 2,
                          top: 7,
                          child: const CoffeeBeans(count: 1, size: _bean),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.balanceSourShort),
              Text(l10n.balanceEvenShort),
              Text(l10n.balanceBitterShort),
            ],
          ),
        ],
      ),
    );
  }
}
