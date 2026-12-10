import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/domain/brew_file.dart';
import 'package:brewdex/features/milks/domain/milk.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';

Grinder grinder(String id, String name, {int day = 1}) =>
    Grinder(id: id, name: name, createdAt: DateTime.utc(2026, 11, day));

BrewFile fileOf(List<Grinder> grinders, {Stamps deleted = const {}}) =>
    BrewFile(
      data: BrewData(grinders: grinders),
      updatedAt: BrewFile.of(BrewData(grinders: grinders)).updatedAt,
      deleted: deleted,
    );

String iso(int day, [int hour = 0]) =>
    DateTime.utc(2026, 12, day, hour).toIso8601String();

void main() {
  group('carimbos na gravação', () {
    final start = BrewFile.of(BrewData(grinders: [grinder('g1', 'K6')]));

    test('sem histórico, cada registro mudou quando foi criado', () {
      expect(start.updatedAt['grinders'], {'g1': iso2611(1)});
      expect(start.stampOf('grinders', grinder('g1', 'K6')), iso2611(1));
      // Sem carimbo nenhum, vale o createdAt.
      final bare = BrewFile(data: BrewData(grinders: [grinder('g1', 'K6')]));
      expect(bare.stampOf('grinders', grinder('g1', 'K6')), iso2611(1));
    });

    test('o novo e o alterado ganham a hora; o igual mantém', () {
      final after = start.changed(
        BrewData(grinders: [grinder('g1', 'K6'), grinder('g2', 'Comandante')]),
        DateTime.utc(2026, 12, 1, 9),
      );
      expect(after.updatedAt['grinders'], {'g1': iso2611(1), 'g2': iso(1, 9)});

      final renamed = after.changed(
        BrewData(
          grinders: [grinder('g1', 'K6 Pro'), grinder('g2', 'Comandante')],
        ),
        DateTime.utc(2026, 12, 2),
      );
      expect(renamed.updatedAt['grinders'], {'g1': iso(2), 'g2': iso(1, 9)});
    });

    test('o que sumiu vira exclusão; o que volta perde a marca', () {
      final gone = start.changed(const BrewData(), DateTime.utc(2026, 12, 3));
      expect(gone.deleted, {
        'grinders': {'g1': iso(3)},
      });

      final back = gone.changed(start.data, DateTime.utc(2026, 12, 4));
      expect(back.deleted, isEmpty);
      expect(back.updatedAt['grinders'], {'g1': iso(4)});
    });

    test('substituir: fica o novo, e o que só havia aqui vira exclusão', () {
      final incoming = fileOf([grinder('g2', 'Comandante')]);
      final replaced = start.replacedBy(incoming, DateTime.utc(2026, 12, 5));

      expect(replaced.data, incoming.data);
      expect(replaced.updatedAt, incoming.updatedAt);
      expect(replaced.deleted, {
        'grinders': {'g1': iso(5)},
      });
    });
  });

  test('importar: o diferente ganha a hora; o igual mantém (#53)', () {
    final here = fileOf([grinder('g1', 'K6'), grinder('g2', 'Comandante')]);
    final backup = fileOf([grinder('g1', 'K6'), grinder('g3', 'Timemore')]);

    final imported = here.imported(backup, DateTime.utc(2026, 12, 2));

    expect(imported.data, backup.data);
    expect(imported.updatedAt['grinders'], {'g1': iso2611(1), 'g3': iso(2)});
    expect(imported.deleted, {
      'grinders': {'g2': iso(2)},
    });
  });

  group('JSON', () {
    test('vai e volta com carimbos, exclusões e aparelhos', () {
      final file = BrewFile(
        data: shotsData(),
        updatedAt: {
          ...BrewFile.of(shotsData()).updatedAt,
          'shots': {
            ...BrewFile.of(shotsData()).updatedAt['shots']!,
            's1': iso(1, 9),
          },
        },
        deleted: {
          'shots': {'s9': iso(1)},
        },
        devices: {'abc': iso(1, 10)},
        arrived: {
          'shots': {'s9': iso(1, 11)},
        },
      );

      final back = BrewFile.fromJson(file.toJson());

      expect(back.data, file.data);
      expect(back.updatedAt, file.updatedAt);
      expect(back.deleted, file.deleted);
      expect(back.devices, file.devices);
      expect(back.arrived, file.arrived);
    });

    test('sem os campos do sync, começa sem histórico', () {
      final back = BrewFile.fromJson(shotsData().toJson());

      expect(back.updatedAt, BrewFile.of(shotsData()).updatedAt);
      expect(back.deleted, isEmpty);
      expect(back.devices, isEmpty);
    });
  });

  group('junção', () {
    test('o que só existe de um lado entra', () {
      final merged = mergeBrewFiles(
        fileOf([grinder('g1', 'K6')]),
        fileOf([grinder('g2', 'Comandante')]),
      );

      expect(merged.data.grinders.map((g) => g.id), ['g1', 'g2']);
    });

    test('os leites (#93) também se juntam e se apagam', () {
      final milk = Milk(
        id: 'm1',
        name: 'Italac integral',
        createdAt: DateTime.utc(2026, 12, 10),
      );
      final withMilk = BrewFile.of(BrewData(milks: [milk]));
      final deleted = withMilk.changed(
        const BrewData(),
        DateTime.utc(2026, 12, 11),
      );

      expect(
        mergeBrewFiles(const BrewFile(data: BrewData()), withMilk).data.milks,
        [milk],
      );
      expect(deleted.deleted, {
        'milks': {'m1': DateTime.utc(2026, 12, 11).toIso8601String()},
      });
      expect(mergeBrewFiles(withMilk, deleted).data.milks, isEmpty);
    });

    test('nos dois lados, vale a mudança mais recente', () {
      final old = fileOf([grinder('g1', 'K6')]);
      final newer = old.changed(
        BrewData(grinders: [grinder('g1', 'K6 Pro')]),
        DateTime.utc(2026, 12, 2),
      );

      for (final merged in [
        mergeBrewFiles(old, newer),
        mergeBrewFiles(newer, old),
      ]) {
        expect(merged.data.grinders.single.name, 'K6 Pro');
        expect(merged.updatedAt['grinders'], {'g1': iso(2)});
      }
    });

    test('exclusão mais nova que a mudança apaga', () {
      final kept = fileOf([grinder('g1', 'K6')]);
      final deleted = kept.changed(const BrewData(), DateTime.utc(2026, 12, 3));

      for (final merged in [
        mergeBrewFiles(kept, deleted),
        mergeBrewFiles(deleted, kept),
      ]) {
        expect(merged.data.grinders, isEmpty);
        expect(merged.deleted, {
          'grinders': {'g1': iso(3)},
        });
      }
    });

    test('mudança depois da exclusão mantém o registro', () {
      final deleted = fileOf(
        const [],
        deleted: {
          'grinders': {'g1': iso(3)},
        },
      );
      final edited = fileOf([grinder('g1', 'K6')]).changed(
        BrewData(grinders: [grinder('g1', 'K6 Pro')]),
        DateTime.utc(2026, 12, 4),
      );

      final merged = mergeBrewFiles(deleted, edited);

      expect(merged.data.grinders.single.name, 'K6 Pro');
      expect(merged.deleted, isEmpty);
    });

    test('as marcas e os aparelhos dos dois lados se somam', () {
      final a = BrewFile(
        data: const BrewData(),
        deleted: {
          'shots': {'s1': iso(1), 's2': iso(5)},
        },
        devices: {'x': iso(1), 'y': iso(4)},
      );
      final b = BrewFile(
        data: const BrewData(),
        deleted: {
          'shots': {'s2': iso(2), 's3': iso(3)},
        },
        devices: {'x': iso(2), 'z': iso(3)},
      );

      final merged = mergeBrewFiles(a, b);

      expect(merged.deleted, {
        'shots': {'s1': iso(1), 's2': iso(5), 's3': iso(3)},
      });
      expect(merged.devices, {'x': iso(2), 'y': iso(4), 'z': iso(3)});
    });

    test(
      'mesma data com conteúdos diferentes: os dois lados escolhem igual',
      () {
        final a = fileOf([grinder('g1', 'A')]);
        final b = fileOf([grinder('g1', 'B')]);

        expect(
          mergeBrewFiles(a, b).data.grinders.single.name,
          mergeBrewFiles(b, a).data.grinders.single.name,
        );
      },
    );

    test('junta grãos e extrações também', () {
      final merged = mergeBrewFiles(
        BrewFile.of(shotsData()),
        BrewFile.of(beansData()),
      );

      expect(merged.data.beans.map((b) => b.id), ['b1', 'b2', 'b3', 'b4']);
      expect(merged.data.shots.map((s) => s.id), ['s1', 's2', 's3']);
    });
  });

  group('limpeza das exclusões (#45)', () {
    final deletedG1 = fileOf(
      const [],
      deleted: {
        'grinders': {'g1': iso(1)},
      },
    );

    test('a exclusão chega no primeiro sync depois dela', () {
      final synced = deletedG1.synced('phone', DateTime.utc(2026, 12, 2));

      expect(synced.arrived, {
        'grinders': {'g1': iso(2)},
      });
      expect(synced.devices, {'phone': iso(2)});
      // A chegada não muda nos syncs seguintes.
      expect(
        synced.synced('phone', DateTime.utc(2026, 12, 3)).arrived,
        synced.arrived,
      );
    });

    test('some só depois de 30 dias e de todos sincronizarem', () {
      final both = deletedG1
          .synced('phone', DateTime.utc(2026, 12, 2))
          .synced('pc', DateTime.utc(2026, 12, 2));
      // 40 dias depois, só o celular sincronizou: o PC ainda não a viu.
      final later = both.synced('phone', DateTime.utc(2027, 1, 11));
      expect(later.deleted, isNotEmpty);

      // O PC sincroniza: todos já a receberam, e faz mais de 30 dias.
      final done = later
          .synced('pc', DateTime.utc(2027, 1, 11))
          .synced('phone', DateTime.utc(2027, 1, 11, 1));
      expect(done.deleted, isEmpty);
      expect(done.arrived, isEmpty);
    });

    test('quem não sincroniza há meio ano deixa de segurar', () {
      final both = deletedG1
          .synced('phone', DateTime.utc(2026, 12, 2))
          .synced('pc', DateTime.utc(2026, 12, 2));
      final later = both.synced('phone', DateTime.utc(2027, 7));

      expect(later.devices.keys, ['phone']);
      expect(later.deleted, isEmpty);
    });

    test('na junção, vale a chegada mais antiga', () {
      final a = BrewFile(
        data: const BrewData(),
        deleted: {
          'grinders': {'g1': iso(1)},
        },
        arrived: {
          'grinders': {'g1': iso(3)},
        },
      );
      final b = BrewFile(
        data: const BrewData(),
        deleted: {
          'grinders': {'g1': iso(1)},
        },
        arrived: {
          'grinders': {'g1': iso(2)},
          'shots': {'velho': iso(1)},
        },
      );

      for (final merged in [mergeBrewFiles(a, b), mergeBrewFiles(b, a)]) {
        expect(merged.arrived, {
          'grinders': {'g1': iso(2)},
        });
      }
    });

    test('o registro que volta perde a chegada da exclusão', () {
      final synced = deletedG1.synced('phone', DateTime.utc(2026, 12, 2));
      final back = synced.changed(
        BrewData(grinders: [grinder('g1', 'K6')]),
        DateTime.utc(2026, 12, 3),
      );

      expect(back.arrived, isEmpty);
    });
  });
}

String iso2611(int day) => DateTime.utc(2026, 11, day).toIso8601String();
