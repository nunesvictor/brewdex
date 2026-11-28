import 'package:brewdex/features/beans/domain/bean.dart';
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

/// "Hoje" nos testes de grãos: 28/11/2026, 10h.
final today = DateTime(2026, 11, 28, 10);

/// Três grãos abertos e um arquivado. O Cerrado tem a extração mais
/// recente; o Mantiqueira tem uma mais antiga; o Sítio, nenhuma (vale o
/// cadastro, o mais antigo).
BrewData beansData() => BrewData(
  beans: [
    Bean(
      id: 'b1',
      roaster: 'Torrefação Exemplo',
      name: 'Mantiqueira',
      createdAt: DateTime.utc(2026, 11, 20),
      origin: 'Sul de Minas',
      process: CoffeeProcess.natural,
      variety: 'Catuaí Amarelo',
      roastDate: DateTime(2026, 11, 20),
      notes: 'Doce, chocolate ao leite.',
    ),
    Bean(
      id: 'b2',
      roaster: 'Torrefação Exemplo',
      name: 'Cerrado Mineiro',
      createdAt: DateTime.utc(2026, 11, 10),
      process: CoffeeProcess.washed,
      roastDate: DateTime(2026, 11, 13),
    ),
    Bean(
      id: 'b3',
      roaster: 'Outra Torrefação',
      name: 'Sítio Exemplo',
      createdAt: DateTime.utc(2026, 11),
    ),
    Bean(
      id: 'b4',
      roaster: 'Torrefação Exemplo',
      name: 'Bourbon Amarelo',
      createdAt: DateTime.utc(2026, 10),
      process: CoffeeProcess.natural,
      archived: true,
    ),
  ],
  shots: [
    for (final (id, bean, day) in [
      ('s1', 'b1', 21),
      ('s2', 'b2', 27),
      ('s3', 'b4', 2),
    ])
      Shot(
        id: id,
        beanId: bean,
        doseGrams: 18,
        yieldGrams: 36,
        timeSeconds: 28,
        createdAt: DateTime.utc(2026, 11, day),
      ),
  ],
);
