import 'package:brewdex/features/tasting/domain/flavor_wheel.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'shot.freezed.dart';
part 'shot.g.dart';

/// O método de preparo. O campo existe desde a v0.1 (só espresso); o coado
/// entrou na v0.4 (#62) e a prensa francesa, na v1.0 (#138).
enum BrewMethod {
  espresso,

  /// Coado no suporte (tipo Melitta), com filtro de papel. A dose é o pó e o
  /// rendimento é a água despejada.
  pourOver,

  /// Prensa francesa, em infusão: o pó fica na água e o êmbolo desce no
  /// fim. Como no coado, a dose é o pó e o rendimento é a água; o tempo é
  /// o da infusão.
  frenchPress;

  /// Pó e água, sem porta-filtro nem bebida: o coado e a prensa.
  bool get brewed => this != espresso;
}

/// O tamanho do filtro (a cesta do porta-filtro): de 1 ou de 2 xícaras
/// (#33).
enum BasketSize { oneCup, twoCups }

/// A parede do filtro: simples (a extração depende só da moagem) ou dupla,
/// a pressurizada, que segura a pressão mesmo com moagem grossa (#33).
enum BasketWall { singleWall, doubleWall }

/// O estilo do espresso (#131): o ristretto, mais curto (1:1 a 1:1,5), o
/// normal (perto de 1:2) e o lungo, mais longo (1:2,5 a 1:3).
enum EspressoStyle { ristretto, normal, lungo }

/// A bebida feita com o espresso: com leite (#93) ou com água (#132). Sem
/// bebida, é só o espresso. "Outra" usa os campos do leite.
enum Drink {
  macchiato,
  cortado,
  flatWhite,
  cappuccino,
  latte,

  /// Água quente e o espresso (#132).
  americano,

  /// O espresso por cima da água quente, para manter a crema (#132).
  longBlack,

  /// Água gelada, gelo e o espresso (#132).
  icedAmericano,

  /// Tônica gelada, gelo e o espresso por cima (#132).
  espressoTonic,
  other,
}

/// Como o leite foi medido (#93): a jarra com marcas mede ml; a balança, g.
enum MilkUnit { ml, g }

/// A espuma do leite vaporizado (#93): fina (flat white), cremosa (latte) ou
/// alta (cappuccino).
enum Foam { thin, creamy, thick }

/// Uma extração (um espresso ou um coado), ligada ao grão usado.
@freezed
abstract class Shot with _$Shot {
  const factory Shot({
    required String id,
    required String beanId,
    required double doseGrams,
    required double yieldGrams,
    required DateTime createdAt,
    // Obrigatório no espresso; no coado, opcional (#62).
    int? timeSeconds,
    @Default(BrewMethod.espresso) BrewMethod method,
    String? grinderId,
    // Texto: cada moedor numera do seu jeito (`12`, `2.3.1`, `18 cliques`).
    String? grindSetting,
    int? temperatureC,
    // O filtro usado (#33). Opcionais: as extrações da v0.1 não têm. Um
    // valor que este app não conhece (de uma versão nova) vira `null`.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    BasketSize? basketSize,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    BasketWall? basketWall,
    // De 1 a 5.
    int? rating,
    // A degustação (#75): os ids dos sabores sentidos (ver `Flavor`) e
    // acidez, doçura, amargor e corpo. Um id ou nível que o app não conhece
    // (de uma versão nova) é ignorado na tela; o id continua salvo.
    @Default(<String>[]) List<String> flavors,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    TasteLevel? acidity,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    TasteLevel? sweetness,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    TasteLevel? bitterness,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    TasteLevel? body,
    String? notes,
    // A bebida com leite (#93), só no espresso. Um valor que este app não
    // conhece (de uma versão nova) vira `null`.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Drink? drink,
    // O leite cadastrado (#97). Pode apontar para um leite apagado: a tela
    // trata como "sem leite cadastrado".
    String? milkId,
    double? milkAmount,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    MilkUnit? milkUnit,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Foam? foam,
    // O estilo do espresso (#131). `null` é o normal, como nas extrações de
    // antes do formato 9.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    EspressoStyle? style,
    // A água (ou a tônica) da bebida com água, em ml (#132).
    int? waterMl,
  }) = _Shot;

  const Shot._();

  factory Shot.fromJson(Map<String, dynamic> json) => _$ShotFromJson(json);

  /// A proporção rendimento ÷ dose (36 g de 18 g = 2,0, o "1:2"). Calculada,
  /// nunca salva: um valor salvo ficaria errado quando a dose fosse editada.
  double get ratio => yieldGrams / doseGrams;

  /// O estilo do espresso, com o normal no lugar de `null` (#131).
  EspressoStyle get espressoStyle => style ?? EspressoStyle.normal;
}
