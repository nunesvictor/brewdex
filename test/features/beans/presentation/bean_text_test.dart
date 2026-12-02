import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/presentation/bean_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/helpers.dart';

void main() {
  // No app, as traduções do Material carregam os formatos de data.
  setUpAll(() async {
    await initializeDateFormatting('pt');
    await initializeDateFormatting('en');
  });

  Bean bean({
    CoffeeProcess? process,
    DateTime? roastDate,
    DateTime? openedDate,
  }) => Bean(
    id: 'b',
    roaster: 'X',
    name: 'Y',
    createdAt: today,
    process: process,
    roastDate: roastDate,
    openedDate: openedDate,
  );

  test('processo e dias desde a torra, só o que existe', () {
    expect(
      beanSummary(
        ptText,
        bean(process: CoffeeProcess.natural, roastDate: DateTime(2026, 11, 20)),
        today,
      ),
      'Natural · torrado há 8 dias',
    );
    expect(
      beanSummary(ptText, bean(roastDate: DateTime(2026, 11, 27)), today),
      'torrado ontem',
    );
    expect(
      beanSummary(enText, bean(roastDate: DateTime(2026, 11, 28)), today),
      'roasted today',
    );
    expect(beanSummary(ptText, bean(), today), '');
  });

  test('sem data de torra, a idade vem da abertura; com as duas, a torra', () {
    expect(
      beanSummary(ptText, bean(openedDate: DateTime(2026, 11, 23)), today),
      'aberto há 5 dias',
    );
    expect(
      beanSummary(enText, bean(openedDate: DateTime(2026, 11, 28)), today),
      'opened today',
    );
    expect(
      beanSummary(
        ptText,
        bean(
          roastDate: DateTime(2026, 11, 20),
          openedDate: DateTime(2026, 11, 27),
        ),
        today,
      ),
      'torrado há 8 dias',
    );
  });

  test('data no formato do idioma', () {
    expect(formatDate(ptText, DateTime(2026, 11, 20)), '20/11/2026');
    expect(formatDate(enText, DateTime(2026, 11, 20)), '11/20/2026');
  });

  test('pó: "Pó" antes do resto (#64)', () {
    final ground = Bean(
      id: 'p',
      roaster: 'R',
      name: 'N',
      createdAt: DateTime.utc(2026),
      ground: true,
      openedDate: DateTime(2026, 11, 26),
    );

    expect(beanSummary(ptText, ground, today), 'Pó · aberto há 2 dias');
  });
}
