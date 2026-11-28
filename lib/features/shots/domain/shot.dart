import 'package:freezed_annotation/freezed_annotation.dart';

part 'shot.freezed.dart';
part 'shot.g.dart';

/// O método de preparo. Só espresso na v0.1; o campo existe para o coado
/// entrar depois sem migrar os registros antigos.
enum BrewMethod { espresso }

/// Uma extração (um shot de espresso), ligada ao grão usado.
@freezed
abstract class Shot with _$Shot {
  const factory Shot({
    required String id,
    required String beanId,
    required double doseGrams,
    required double yieldGrams,
    required int timeSeconds,
    required DateTime createdAt,
    @Default(BrewMethod.espresso) BrewMethod method,
    String? grinderId,
    // Texto: cada moedor numera do seu jeito (`12`, `2.3.1`, `18 cliques`).
    String? grindSetting,
    int? temperatureC,
    // De 1 a 5.
    int? rating,
    String? notes,
  }) = _Shot;

  const Shot._();

  factory Shot.fromJson(Map<String, dynamic> json) => _$ShotFromJson(json);

  /// A proporção rendimento ÷ dose (36 g de 18 g = 2,0, o "1:2"). Calculada,
  /// nunca salva: um valor salvo ficaria errado quando a dose fosse editada.
  double get ratio => yieldGrams / doseGrams;
}
