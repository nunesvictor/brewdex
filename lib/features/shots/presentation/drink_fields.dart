import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/features/milks/presentation/milk_text.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A bebida com leite no preparo do espresso (#94): um campo de uma linha
/// ("Bebida: Só o espresso ▾"). Escolhida a bebida, aparecem a dica, o
/// leite com a unidade, qual leite e a espuma, todos em campos comuns ou
/// listas suspensas (sem botões de alternância, decidido no mock).
class DrinkFields extends StatelessWidget {
  const DrinkFields({
    required this.drink,
    required this.amount,
    required this.unit,
    required this.milkId,
    required this.foam,
    required this.milks,
    required this.onDrink,
    required this.onUnit,
    required this.onMilk,
    required this.onNewMilk,
    required this.onFoam,
    required this.water,
    this.milkPicks = 0,
    this.amountError,
    this.waterError,
    super.key,
  });

  final Drink? drink;
  final TextEditingController amount;
  final MilkUnit unit;
  final String? milkId;
  final Foam? foam;

  /// Os leites cadastrados, em ordem.
  final List<Milk> milks;
  final ValueChanged<Drink?> onDrink;
  final ValueChanged<MilkUnit> onUnit;
  final ValueChanged<String?> onMilk;

  /// "Novo leite…": cadastra pelo diálogo; o formulário escolhe o novo.
  final VoidCallback onNewMilk;
  final ValueChanged<Foam?> onFoam;

  /// Quantas vezes o "Novo leite…" foi tocado: refaz a lista, para ela não
  /// ficar parada no "Novo leite…" quando o diálogo é cancelado.
  final int milkPicks;
  final String? amountError;

  /// A água (ou a tônica) da bebida com água, em ml (#132).
  final TextEditingController water;
  final String? waterError;

  /// O item "Novo leite…" da lista: não é um leite, abre o diálogo.
  static const _newMilk = '\u0000new';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final drink = this.drink;
    const gap = SizedBox(height: 16);
    DropdownMenuItem<Object?> item(Drink d) =>
        DropdownMenuItem(value: d, child: Text(drinkLabel(l10n, d)));
    DropdownMenuItem<Object?> header(String text) => DropdownMenuItem(
      value: text,
      enabled: false,
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          color: scheme.primary,
          letterSpacing: 0.6,
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Os grupos "Com leite" e "Com água" (#132) são itens desligados, com
        // um texto como valor: por isso a lista é de `Object?`.
        DropdownButtonFormField<Object?>(
          initialValue: drink,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.shotDrinkLabel),
          items: [
            DropdownMenuItem(child: Text(l10n.drinkNone)),
            header(l10n.drinkGroupMilk),
            for (final d in Drink.values)
              if (!isWaterDrink(d) && d != Drink.other) item(d),
            header(l10n.drinkGroupWater),
            for (final d in Drink.values)
              if (isWaterDrink(d)) item(d),
            item(Drink.other),
          ],
          onChanged: (value) => onDrink(value as Drink?),
        ),
        if (drink != null) ...[
          if (drinkHint(l10n, drink, unit) case final hint?) ...[
            const SizedBox(height: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${drinkLabel(l10n, drink)}: ',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextSpan(text: hint),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
          gap,
          if (isWaterDrink(drink))
            TextField(
              controller: water,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: waterLabel(l10n, drink),
                suffixText: 'ml',
                errorText: waterError,
              ),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                    ],
                    decoration: InputDecoration(
                      labelText: l10n.shotMilkLabel,
                      errorText: amountError,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 110,
                  child: DropdownButtonFormField<MilkUnit>(
                    initialValue: unit,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.shotMilkUnitLabel,
                    ),
                    items: [
                      for (final u in MilkUnit.values)
                        DropdownMenuItem(
                          value: u,
                          child: Text(milkUnitLabel(l10n, u)),
                        ),
                    ],
                    onChanged: (u) => onUnit(u!),
                  ),
                ),
              ],
            ),
            gap,
            DropdownButtonFormField<String?>(
              // A lista guarda o valor escolhido; a chave a refaz depois do
              // "Novo leite…", salvo ou cancelado.
              key: ValueKey('milk-$milkPicks'),
              initialValue: milkId,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.shotMilkWhich),
              // Na lista, o tipo ao lado do nome, em cinza; escolhido, o
              // campo mostra só o nome, para caber (#123).
              selectedItemBuilder: (context) => [
                Text(l10n.shotMilkNone),
                for (final m in milks)
                  Text(m.name, overflow: TextOverflow.ellipsis),
                Text(l10n.shotMilkNew),
              ],
              items: [
                DropdownMenuItem(child: Text(l10n.shotMilkNone)),
                for (final m in milks)
                  DropdownMenuItem(
                    value: m.id,
                    child: Text.rich(
                      TextSpan(
                        text: m.name,
                        children: [
                          if (milkDescription(l10n, m) case final about?)
                            TextSpan(
                              text: ' · $about',
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                        ],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                DropdownMenuItem(
                  value: _newMilk,
                  child: Text(
                    l10n.shotMilkNew,
                    style: TextStyle(
                      color: scheme.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
              onChanged: (id) => id == _newMilk ? onNewMilk() : onMilk(id),
            ),
            gap,
            DropdownButtonFormField<Foam?>(
              initialValue: foam,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.shotFoamLabel),
              items: [
                const DropdownMenuItem(child: Text('—')),
                for (final f in Foam.values)
                  DropdownMenuItem(value: f, child: Text(foamLabel(l10n, f))),
              ],
              onChanged: onFoam,
            ),
          ],
        ],
      ],
    );
  }
}
