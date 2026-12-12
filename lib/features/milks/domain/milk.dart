import 'package:freezed_annotation/freezed_annotation.dart';

part 'milk.freezed.dart';
part 'milk.g.dart';

/// O tipo do leite (#97), para agrupar marcas diferentes do mesmo leite.
/// Sem lactose não é tipo: é o [Milk.lactoseFree], de qualquer tipo (#118).
enum MilkKind { whole, semiSkimmed, skimmed, plant, other }

/// Um leite cadastrado (#97), como o moedor: a extração com leite aponta
/// para ele, e dá para descobrir depois qual leite fica melhor em cada
/// bebida.
@freezed
abstract class Milk with _$Milk {
  const factory Milk({
    required String id,
    required String name,
    required DateTime createdAt,
    // Um tipo que este app não conhece (de uma versão nova) vira `null`.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    MilkKind? kind,
    // Zero lactose, de qualquer tipo (#118). O vegetal não tem lactose, e
    // fica sempre `false`.
    @Default(false) bool lactoseFree,
  }) = _Milk;

  factory Milk.fromJson(Map<String, dynamic> json) => _$MilkFromJson(json);
}
