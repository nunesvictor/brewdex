import 'package:freezed_annotation/freezed_annotation.dart';

part 'grinder.freezed.dart';
part 'grinder.g.dart';

/// Um moedor. A regulagem ("12") só faz sentido junto dele, por isso a
/// extração guarda o moedor usado.
@freezed
abstract class Grinder with _$Grinder {
  const factory Grinder({
    required String id,
    required String name,
    required DateTime createdAt,
  }) = _Grinder;

  factory Grinder.fromJson(Map<String, dynamic> json) =>
      _$GrinderFromJson(json);
}
