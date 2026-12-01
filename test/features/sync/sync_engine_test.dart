import 'dart:convert';

import 'package:brewdex/features/grinders/domain/grinder.dart';
import 'package:brewdex/features/local/domain/brew_data.dart';
import 'package:brewdex/features/local/domain/brew_file.dart';
import 'package:brewdex/features/local/domain/schema.dart';
import 'package:brewdex/features/sync/data/dropbox_client.dart';
import 'package:brewdex/features/sync/domain/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_dropbox.dart';

final day = DateTime.utc(2026, 12);

/// Um aparelho: o documento em memória, com as mesmas contas do
/// `BrewDataNotifier` (carimbar, juntar, substituir).
class _Device implements SyncTarget {
  BrewFile file = const BrewFile(data: BrewData());

  void addGrinder(String id, String name, {DateTime? at}) {
    file = file.changed(
      file.data.copyWith(
        grinders: [
          ...file.data.grinders,
          Grinder(id: id, name: name, createdAt: day),
        ],
      ),
      at ?? day,
    );
  }

  void deleteGrinder(String id, DateTime at) {
    file = file.changed(
      file.data.copyWith(
        grinders: [
          for (final g in file.data.grinders)
            if (g.id != id) g,
        ],
      ),
      at,
    );
  }

  List<String> get grinders => [for (final g in file.data.grinders) g.name];

  @override
  BrewFile currentFile() => file;

  @override
  Future<void> apply(BrewFile remote, {required bool merge}) async {
    file = merge ? mergeBrewFiles(file, remote) : file.replacedBy(remote, day);
  }

  @override
  Future<void> markSynced(String device, DateTime at) async {
    file = file.synced(device, at);
  }
}

void main() {
  late FakeDropbox dropbox;

  SyncEngine engine(_Device device, {String id = 'phone', DateTime? at}) =>
      SyncEngine(
        client: DropboxClient(dropbox.dio(), appKey: 'k', refreshToken: 'rt'),
        target: device,
        device: id,
        now: () => at ?? day,
      );

  List<String> remoteGrinders() => [
    for (final g in dropbox.content!['grinders'] as List)
      (g as Map)['name'] as String,
  ];

  setUp(() => dropbox = FakeDropbox());

  test('primeiro sync envia; sem mudanças, não envia de novo', () async {
    final phone = _Device()..addGrinder('g1', 'K6');
    expect(await engine(phone).sync(), (pulled: false, pushed: true));
    expect(dropbox.content?['schemaVersion'], currentSchemaVersion);
    final rev = dropbox.rev;
    expect(await engine(phone).sync(), (pulled: false, pushed: false));
    expect(dropbox.rev, rev);
  });

  test('dois aparelhos: cada um recebe o que o outro fez', () async {
    final phone = _Device()..addGrinder('g1', 'K6');
    final pc = _Device();
    await engine(phone).sync();
    pc.addGrinder('g2', 'Comandante');
    expect(await engine(pc, id: 'pc').sync(), (pulled: true, pushed: true));
    expect(pc.grinders, unorderedEquals(['K6', 'Comandante']));
    // O Dropbox já tem tudo: só recebe, sem enviar de novo.
    expect(await engine(phone).sync(), (pulled: true, pushed: false));
    expect(phone.grinders, unorderedEquals(['K6', 'Comandante']));
  });

  test('só este aparelho mudou: envia, sem contar como recebido', () async {
    final phone = _Device()..addGrinder('g1', 'K6');
    await engine(phone).sync();
    phone.addGrinder('g2', 'Comandante');
    expect(await engine(phone).sync(), (pulled: false, pushed: true));
  });

  test('apagar num aparelho apaga no outro, sem voltar', () async {
    final phone = _Device()..addGrinder('g1', 'K6');
    final pc = _Device();
    await engine(phone).sync();
    await engine(pc, id: 'pc').sync();
    pc.deleteGrinder('g1', day.add(const Duration(hours: 1)));
    await engine(pc, id: 'pc').sync();
    await engine(phone).sync();

    expect(phone.grinders, isEmpty);
    expect(remoteGrinders(), isEmpty);
  });

  test('primeira conexão: usar só os do Dropbox ou só os daqui', () async {
    final remote = _Device()..addGrinder('g1', 'K6');
    await engine(remote).sync();

    final useRemote = _Device()..addGrinder('g2', 'Comandante');
    expect(await engine(useRemote).sync(mode: FirstSync.useRemote), (
      pulled: true,
      pushed: true,
    ));
    expect(useRemote.grinders, ['K6']);

    final useLocal = _Device()..addGrinder('g3', 'Timemore');
    expect(await engine(useLocal).sync(mode: FirstSync.useLocal), (
      pulled: false,
      pushed: true,
    ));
    expect(useLocal.grinders, ['Timemore']);
    expect(remoteGrinders(), ['Timemore']);
  });

  test('outro aparelho envia no meio: junta e tenta de novo', () async {
    final phone = _Device()..addGrinder('g1', 'K6');
    final pc = _Device()..addGrinder('g2', 'Comandante');
    dropbox.beforeUpload = () => dropbox.put(encodeBrewFile(pc.file));

    expect(await engine(phone).sync(), (pulled: true, pushed: true));
    expect(phone.grinders, unorderedEquals(['K6', 'Comandante']));
    expect(remoteGrinders(), unorderedEquals(['K6', 'Comandante']));
  });

  test('conflito em todas as tentativas: desiste com o erro', () async {
    final phone = _Device()..addGrinder('g1', 'K6');
    final other = encodeBrewFile(const BrewFile(data: BrewData()));
    final sync = SyncEngine(
      client: DropboxClient(dropbox.dio(), appKey: 'k', refreshToken: 'r'),
      target: phone,
      device: 'phone',
      maxAttempts: 2,
    );
    var uploads = 0;
    void conflict() {
      uploads++;
      dropbox
        ..put(other)
        ..beforeUpload = conflict;
    }

    dropbox.beforeUpload = conflict;
    await expectLater(sync.sync(), throwsA(isA<DropboxConflictException>()));
    expect(uploads, 2);
  });

  test('sem mudança, avisa o Dropbox uma vez por dia', () async {
    final phone = _Device();
    expect((await engine(phone).sync()).pushed, isTrue);
    final hour = day.add(const Duration(hours: 1));
    expect((await engine(phone, at: hour).sync()).pushed, isFalse);
    final next = day.add(const Duration(days: 1));
    expect((await engine(phone, at: next).sync()).pushed, isTrue);
    expect(dropbox.content!['devices'], {'phone': '2026-12-02T00:00:00.000Z'});
  });

  test('o arquivo do Dropbox é lido como os dados do aparelho', () {
    final file = BrewFile.of(const BrewData());
    expect(
      readRemote(utf8.encode(jsonEncode(encodeBrewFile(file)))).data,
      file.data,
    );
    expect(
      () => readRemote(utf8.encode('{quebrado')),
      throwsA(isA<DataFailure>()),
    );
    expect(
      () => readRemote(utf8.encode('{"schemaVersion": 99}')),
      throwsA(
        isA<DataFailure>().having(
          (f) => f.problem,
          'problem',
          DataProblem.newerVersion,
        ),
      ),
    );
  });

  test('sameData ignora a ordem dos registros e os aparelhos', () {
    final a = _Device()
      ..addGrinder('g1', 'A')
      ..addGrinder('g2', 'B');
    final b = BrewFile(
      data: BrewData(grinders: a.file.data.grinders.reversed.toList()),
      updatedAt: a.file.updatedAt,
      devices: const {'pc': '2026-12-01T00:00:00.000Z'},
    );
    expect(SyncEngine.sameData(a.file, b), isTrue);
    a.addGrinder('g3', 'C');
    expect(SyncEngine.sameData(a.file, b), isFalse);
  });

  test('a marca de exclusão some depois que todos a recebem', () async {
    final phone = _Device()..addGrinder('g1', 'K6');
    final pc = _Device();
    await engine(phone).sync();
    await engine(pc, id: 'pc').sync();
    phone.deleteGrinder('g1', day.add(const Duration(hours: 1)));
    await engine(phone, at: day.add(const Duration(days: 1))).sync();
    Map<String, dynamic> marks() =>
        dropbox.content!['deleted'] as Map<String, dynamic>;
    expect(marks(), isNotEmpty);

    // 40 dias depois, o PC ainda não sincronizou desde a exclusão.
    final later = day.add(const Duration(days: 40));
    await engine(phone, at: later).sync();
    expect(marks(), isNotEmpty);

    // O PC recebe a exclusão; no sync seguinte de cada um, a marca some.
    await engine(pc, id: 'pc', at: later).sync();
    expect(pc.grinders, isEmpty);
    await engine(phone, at: later.add(const Duration(hours: 1))).sync();
    await engine(pc, id: 'pc', at: later.add(const Duration(hours: 2))).sync();
    expect(phone.file.deleted, isEmpty);
    expect(pc.file.deleted, isEmpty);
    expect(marks(), isEmpty);
  });
}
