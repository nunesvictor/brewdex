import 'package:brewdex/core/json/date_only.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'bean.freezed.dart';
part 'bean.g.dart';

/// O processo do café depois da colheita. Os nomes ficam nos `.arb` (ver
/// `CoffeeProcessLabel`); no JSON vai o nome do valor (`natural`).
enum CoffeeProcess { natural, washed, honey, anaerobic, other }

/// A torra do café (#103), da mais clara para a mais escura: a ordem conta
/// na dica de moagem (#104).
enum RoastLevel { light, mediumLight, medium, mediumDark, dark }

/// Um grão (um pacote de café).
@freezed
abstract class Bean with _$Bean {
  const factory Bean({
    required String id,
    required String roaster,
    required String name,
    required DateTime createdAt,
    String? origin,
    // Um processo que este app não conhece (de um arquivo de uma versão
    // mais nova) vira `other` em vez de quebrar a leitura.
    @JsonKey(unknownEnumValue: CoffeeProcess.other) CoffeeProcess? process,
    String? variety,
    @DateOnlyConverter() DateTime? roastDate,
    // Quando o pacote foi aberto: a idade do café quando o pacote não traz
    // a data de torra (#30, formato v2).
    @DateOnlyConverter() DateTime? openedDate,
    // O peso do pacote em gramas, opcional: com ele, o app desconta as doses
    // das extrações e mostra quanto resta (#32).
    double? bagGrams,
    // As receitas de referência, uma por método (#62): método → extração.
    // Moram no grão, e não como um `isReference` em cada extração: assim o
    // próprio formato garante no máximo uma por método.
    @Default(<BrewMethod, String>{}) Map<BrewMethod, String> references,
    // Pacote de pó, já moído (#62): o coado não pede moedor e o frescor conta
    // mais rápido.
    @Default(false) bool ground,
    // As notas que a torrefação escreve no pacote (#75): ids de `Flavor`.
    @Default(<String>[]) List<String> packNotes,
    // Pacote acabou: sai da lista, mas as extrações continuam guardadas.
    @Default(false) bool archived,
    String? notes,
    // A torra (#103, formato v7). Um valor que este app não conhece vira
    // `null`.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    RoastLevel? roastLevel,
    // O pacote anterior do mesmo café (#106): o primeiro espresso do novo
    // começa pela referência dele.
    String? previousBeanId,
  }) = _Bean;

  factory Bean.fromJson(Map<String, dynamic> json) => _$BeanFromJson(json);
}
