import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/shots/domain/shot.dart';

final fixtureDate = DateTime.utc(2026, 11, 28, 9);

/// Dois moedores: o Kingrinder K6 (g1) com [shots] extrações e o Moedor do
/// trabalho (g2) sem nenhuma.
BrewData grinderData({int shots = 12}) => BrewData(
  grinders: [
    Grinder(id: 'g1', name: 'Kingrinder K6', createdAt: fixtureDate),
    Grinder(id: 'g2', name: 'Moedor do trabalho', createdAt: fixtureDate),
  ],
  shots: [
    for (var i = 0; i < shots; i++)
      Shot(
        id: 's$i',
        beanId: 'b1',
        doseGrams: 18,
        yieldGrams: 36,
        timeSeconds: 28,
        createdAt: fixtureDate,
        grinderId: 'g1',
      ),
  ],
);
