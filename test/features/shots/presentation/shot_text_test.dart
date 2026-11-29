import 'package:brewdex/features/shots/presentation/shot_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt');
    await initializeDateFormatting('en');
  });

  test('gramas e proporção com uma casa, no formato do idioma', () {
    expect(formatGrams(ptText, 18), '18,0');
    expect(formatGrams(enText, 18.5), '18.5');
    expect(formatRatio(ptText, 2), '1:2,0');
    expect(formatRatio(enText, 2.111), '1:2.1');
  });

  test('quando: hoje, ontem ou o dia', () {
    expect(
      shotWhen(ptText, DateTime(2026, 11, 28, 9, 5), today),
      'hoje, 09:05',
    );
    expect(
      shotWhen(ptText, DateTime(2026, 11, 27, 9, 10), today),
      'ontem, 09:10',
    );
    expect(
      shotWhen(ptText, DateTime(2026, 11, 25, 8, 40), today),
      '25/11, 08:40',
    );
    expect(
      shotWhen(enText, DateTime(2026, 11, 25, 8, 40), today),
      '11/25, 08:40',
    );
  });
}
