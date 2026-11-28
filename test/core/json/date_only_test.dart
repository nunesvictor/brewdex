import 'package:brewdex/core/json/date_only.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const converter = DateOnlyConverter();

  test('grava só o dia, com zeros à esquerda', () {
    expect(converter.toJson(DateTime(2026, 3, 7, 23, 59)), '2026-03-07');
  });

  test('lê como meia-noite local, ignorando hora e fuso', () {
    expect(converter.fromJson('2026-11-20'), DateTime(2026, 11, 20));
    expect(converter.fromJson('2026-11-20T23:30:00Z'), DateTime(2026, 11, 20));
  });
}
