import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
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

/// Dois leites (#97): o Italac integral (m1) com [shots] extrações e o
/// Piracanjuba zero lactose (m2, integral sem lactose, #118) sem nenhuma.
BrewData milkData({int shots = 2}) => BrewData(
  milks: [
    Milk(
      id: 'm1',
      name: 'Italac integral',
      kind: MilkKind.whole,
      createdAt: fixtureDate,
    ),
    Milk(
      id: 'm2',
      name: 'Piracanjuba zero lactose',
      kind: MilkKind.whole,
      lactoseFree: true,
      createdAt: fixtureDate,
    ),
  ],
  shots: [
    for (var i = 0; i < shots; i++)
      Shot(
        id: 's$i',
        beanId: 'b1',
        doseGrams: 15,
        yieldGrams: 30,
        timeSeconds: 27,
        createdAt: fixtureDate,
        drink: Drink.cappuccino,
        milkId: 'm1',
        milkAmount: 125,
        milkUnit: MilkUnit.g,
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
      openedDate: DateTime(2026, 11, 25),
      bagGrams: 250,
      notes: 'Doce, chocolate ao leite.',
    ),
    Bean(
      id: 'b2',
      roaster: 'Torrefação Exemplo',
      name: 'Cerrado Mineiro',
      createdAt: DateTime.utc(2026, 11, 10),
      process: CoffeeProcess.washed,
      roastDate: DateTime(2026, 11, 13),
      // Uma extração de 18 g: restam 12 g, menos de uma dose (#32).
      bagGrams: 30,
    ),
    Bean(
      id: 'b3',
      roaster: 'Outra Torrefação',
      name: 'Sítio Exemplo',
      createdAt: DateTime.utc(2026, 11),
      openedDate: DateTime(2026, 11, 26),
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

/// O Mantiqueira (b1) com três extrações em dois moedores; o Cerrado (b2)
/// sem nenhuma. "Agora" é [today] (28/11, 10h, horário local).
BrewData shotsData({List<Grinder>? grinders}) => BrewData(
  grinders:
      grinders ??
      [
        Grinder(id: 'g1', name: 'Kingrinder K6', createdAt: fixtureDate),
        Grinder(id: 'g2', name: 'Comandante', createdAt: fixtureDate),
      ],
  beans: [
    Bean(
      id: 'b1',
      roaster: 'Torrefação Exemplo',
      name: 'Mantiqueira',
      createdAt: DateTime.utc(2026, 11, 20),
      references: {BrewMethod.espresso: 's2'},
    ),
    Bean(
      id: 'b2',
      roaster: 'Torrefação Exemplo',
      name: 'Cerrado Mineiro',
      createdAt: DateTime.utc(2026, 11, 10),
    ),
  ],
  shots: [
    Shot(
      id: 's1',
      beanId: 'b1',
      doseGrams: 18,
      yieldGrams: 36,
      timeSeconds: 28,
      createdAt: DateTime(2026, 11, 28, 9, 5).toUtc(),
      grinderId: 'g1',
      grindSetting: '12',
      temperatureC: 93,
      rating: 4,
      notes: 'Doce, um pouco ácido no fim',
    ),
    Shot(
      id: 's2',
      beanId: 'b1',
      doseGrams: 18.5,
      yieldGrams: 38,
      timeSeconds: 24,
      createdAt: DateTime(2026, 11, 27, 9, 10).toUtc(),
      grinderId: 'g2',
    ),
    Shot(
      id: 's3',
      beanId: 'b1',
      doseGrams: 18,
      yieldGrams: 34,
      timeSeconds: 33,
      createdAt: DateTime(2026, 11, 25, 8, 40).toUtc(),
      grindSetting: '11',
    ),
  ],
);
