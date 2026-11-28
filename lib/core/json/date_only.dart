import 'package:json_annotation/json_annotation.dart';

/// Uma data sem hora nem fuso (`2026-11-20`), como a data de torra: o dia
/// é o mesmo em qualquer aparelho. Lida como meia-noite local.
class DateOnlyConverter implements JsonConverter<DateTime, String> {
  const DateOnlyConverter();

  @override
  DateTime fromJson(String json) {
    final date = DateTime.parse(json);
    return DateTime(date.year, date.month, date.day);
  }

  @override
  String toJson(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
