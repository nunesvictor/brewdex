import 'package:brewdex/core/l10n/l10n.dart';
import 'package:brewdex/core/widgets/number_sheet.dart';
import 'package:brewdex/core/widgets/pick_sheets.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/features/milks/presentation/milk_text.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:brewdex/features/shots/domain/shot_rules.dart';
import 'package:brewdex/features/shots/presentation/recipe_row.dart';
import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// A bebida no preparo do espresso (#94, #132). Pela regra dos campos
/// (v1.0.1, `docs/campos.md`), tudo em linhas da receita: a bebida, o leite
/// e a espuma abrem a folha de escolha; o leite, a água e a tônica, a folha
/// do número, com a faixa da bebida em dourado.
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
    required this.onAmount,
    required this.water,
    required this.choices,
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

  /// O leite ou a água mudou na folha do número: o formulário redesenha.
  final VoidCallback onAmount;
  final String? amountError;

  /// A água (ou a tônica) da bebida com água, em ml (#132).
  final TextEditingController water;
  final String? waterError;

  /// As bebidas do grupo escolhido nos copos do preparo (#142): a folha só
  /// mostra estas, e a linha some quando é uma só.
  final List<Drink> choices;

  Future<void> _pickDrink(BuildContext context) async {
    final l10n = context.l10n;
    final chosen = await pickChoice<Drink>(
      context,
      title: l10n.shotDrinkLabel,
      current: drink,
      options: [
        for (final d in choices)
          (
            value: d,
            label: drinkLabel(l10n, d),
            hint: drinkHint(l10n, d, unit) ?? '',
          ),
      ],
    );
    if (chosen case (:final value?)) onDrink(value);
  }

  Future<void> _pickMilk(BuildContext context) async {
    final l10n = context.l10n;
    final chosen = await pickChoice<String>(
      context,
      title: l10n.shotMilkWhich,
      current: milkId,
      unknown: l10n.shotMilkNone,
      options: [
        for (final m in milks)
          (value: m.id, label: m.name, hint: milkDescription(l10n, m) ?? ''),
      ],
      action: (label: l10n.shotMilkNew, onTap: onNewMilk),
    );
    if (chosen case (:final value)) onMilk(value);
  }

  Future<void> _pickFoam(BuildContext context) async {
    final l10n = context.l10n;
    final chosen = await pickChoice<Foam>(
      context,
      title: l10n.shotFoamLabel,
      current: foam,
      unknown: '—',
      options: [
        for (final f in Foam.values)
          (value: f, label: foamLabel(l10n, f), hint: ''),
      ],
    );
    if (chosen case (:final value)) onFoam(value);
  }

  /// A folha do número do leite ou da água: de 10 em 10 ml (o leite em
  /// gramas, de 5 em 5), partindo da faixa da bebida.
  Future<void> _pickAmount(BuildContext context, {required bool milk}) {
    final l10n = context.l10n;
    final drink = this.drink!;
    final field = milk ? amount : water;
    return showNumberSheet(
      context,
      builder: (context, redraw) {
        void changed() {
          redraw();
          onAmount();
        }

        final range = milk ? milkRange(drink, unit) : waterRangeMl(drink);
        final band = range == null
            ? null
            : (min: range.min.toDouble(), max: range.max.toDouble());
        final shown = milk ? milkUnitLabel(l10n, unit) : 'ml';
        final value = parseDecimal(field.text);
        final step = milk && unit == MilkUnit.g ? 5.0 : 10.0;
        String format(double v) => formatGramsShort(l10n, v);
        return NumberSheet(
          title: milk ? l10n.shotMilkLabel : waterLabel(l10n, drink),
          value: value ?? band?.min ?? 0,
          display: field.text.trim(),
          unit: shown,
          step: step,
          format: format,
          band: band,
          status: value == null || band == null
              ? null
              : targetStatus(
                  l10n,
                  value,
                  band,
                  TargetWords.amount,
                  '${range!.min}–${range.max} $shown',
                ),
          onStep: (delta) {
            final next = (value ?? band?.min ?? 0) + delta * step;
            field.text = format(next < 0 ? 0 : next);
            changed();
          },
          header: [
            // O leite em ml ou em gramas (na balança, junto do espresso).
            if (milk)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  for (final u in MilkUnit.values)
                    ChoiceChip(
                      label: Text(milkUnitLabel(l10n, u)),
                      selected: u == unit,
                      onSelected: (_) {
                        onUnit(u);
                        Navigator.of(context).pop();
                      },
                    ),
                ],
              ),
          ],
          hints: [l10n.shotDialHint],
          field: TextField(
            controller: field,
            textAlign: TextAlign.center,
            keyboardType: milk
                ? const TextInputType.numberWithOptions(decimal: true)
                : TextInputType.number,
            inputFormatters: [
              if (milk)
                FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))
              else
                FilteringTextInputFormatter.digitsOnly,
            ],
            onChanged: (_) => changed(),
            decoration: InputDecoration(suffixText: shown),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final drink = this.drink;
    Widget error(String? text) => text == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 4),
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          );
    final milk = milks.where((m) => m.id == milkId).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Os copos do preparo escolhem o grupo (#142); a linha escolhe a
        // bebida dentro dele, e some quando o grupo tem uma só.
        if (choices.length > 1)
          RecipeRow(
            label: l10n.shotDrinkLabel,
            value: drink == null ? '' : drinkLabel(l10n, drink),
            onTap: () => _pickDrink(context),
          ),
        if (drink != null) ...[
          if (drinkHint(l10n, drink, unit) case final hint?)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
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
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
            ),
          if (isWaterDrink(drink)) ...[
            RecipeRow(
              label: waterLabel(l10n, drink),
              value: water.text.trim(),
              detail: 'ml',
              error: waterError != null,
              onTap: () => _pickAmount(context, milk: false),
            ),
            error(waterError),
          ] else ...[
            RecipeRow(
              label: l10n.shotMilkLabel,
              value: amount.text.trim(),
              detail: milkUnitLabel(l10n, unit),
              error: amountError != null,
              onTap: () => _pickAmount(context, milk: true),
            ),
            error(amountError),
            RecipeRow(
              label: l10n.shotMilkWhich,
              value: milk?.name ?? l10n.shotMilkNone,
              onTap: () => _pickMilk(context),
            ),
            RecipeRow(
              label: l10n.shotFoamLabel,
              value: switch (foam) {
                final foam? => foamLabel(l10n, foam),
                null => '',
              },
              onTap: () => _pickFoam(context),
            ),
          ],
        ],
      ],
    );
  }
}
