import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:brewdex/features/shots/domain/shot.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'brew_data.freezed.dart';
part 'brew_data.g.dart';

/// Todos os dados do usuário: o documento que fica salvo no aparelho, que o
/// backup exporta (#10) e que o sync vai mandar ao Dropbox. A versão do
/// formato (`schemaVersion`) entra na gravação, em `schema.dart`.
@freezed
abstract class BrewData with _$BrewData {
  const factory BrewData({
    @Default(<Grinder>[]) List<Grinder> grinders,
    @Default(<Bean>[]) List<Bean> beans,
    @Default(<Shot>[]) List<Shot> shots,
    // Desde a v0.7 (#93).
    @Default(<Milk>[]) List<Milk> milks,
  }) = _BrewData;

  factory BrewData.fromJson(Map<String, dynamic> json) =>
      _$BrewDataFromJson(json);
}
