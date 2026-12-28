// Lê coverage/lcov.info e falha se a cobertura de linhas ficar abaixo do
// mínimo. Arquivos gerados e o main.dart ficam de fora. Copiado do
// iShinyDex.
//
// Uso: dart run tool/check_coverage.dart [minimo=100]
import 'dart:io';

const _excluded = [
  '.g.dart',
  '.freezed.dart',
  'lib/l10n/app_localizations.dart',
  'lib/l10n/app_localizations_en.dart',
  'lib/l10n/app_localizations_pt.dart',
  'lib/main.dart',
  // Só rodam no navegador: a VM dos testes não os carrega (browser.dart só
  // os exporta).
  'lib/core/web/browser.dart',
  'lib/core/web/browser_web.dart',
  // Só roda no app do iPhone (#193): as chamadas aos plugins. Quem escolhe
  // entre ele e o navegador é testado com falsos.
  'lib/core/platform/native.dart',
];

void main(List<String> args) {
  final minimum = args.isEmpty ? 100.0 : double.parse(args.first);
  final file = File('coverage/lcov.info');
  if (!file.existsSync()) {
    stderr.writeln(
      'coverage/lcov.info não encontrado. Rode: flutter test --coverage',
    );
    exit(2);
  }

  final reported = <String>{};
  final uncovered = <String, List<int>>{};
  var total = 0;
  var hit = 0;
  String? current;
  var skip = false;
  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = line.substring(3);
      reported.add(current);
      skip = _excluded.any(current.endsWith);
    } else if (line.startsWith('DA:') && !skip) {
      final [lineNumber, count, ...] = line.substring(3).split(',');
      total++;
      if (int.parse(count) > 0) {
        hit++;
      } else {
        uncovered.putIfAbsent(current!, () => []).add(int.parse(lineNumber));
      }
    }
  }

  final percent = total == 0 ? 100.0 : hit * 100 / total;
  stdout.writeln(
    'Cobertura: ${percent.toStringAsFixed(2)}% ($hit/$total linhas)',
  );
  for (final MapEntry(key: path, value: lines) in uncovered.entries) {
    stdout.writeln('  $path: ${lines.join(', ')}');
  }
  // Arquivos que nenhum teste importou não aparecem no lcov.info.
  final missing = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .map((f) => f.path)
      .where((path) => path.endsWith('.dart'))
      .where((path) => !_excluded.any(path.endsWith))
      .where((path) => !reported.contains(path))
      .where((path) => !_isInterfaceOnly(File(path).readAsStringSync()))
      .toList();
  if (missing.isNotEmpty) {
    stderr.writeln('Arquivos sem nenhum teste:\n  ${missing.join('\n  ')}');
    exit(1);
  }
  if (percent < minimum) {
    stderr.writeln('Abaixo do mínimo de $minimum%.');
    exit(1);
  }
}

/// Arquivos sem linhas executáveis: interfaces (`abstract interface
/// class`), uniões do freezed só com `const factory` e arquivos só com
/// constantes (`app_version.dart`). O lcov não lista nenhum deles.
///
/// Um corpo de método aparece como `) {` ou `) async {`. Parâmetros nomeados
/// (`metodo({`) não contam: vêm depois de `(`, não de `)`.
bool _isInterfaceOnly(String source) =>
    (source.contains('abstract interface class') ||
        source.contains('@freezed') ||
        _onlyConstants(source)) &&
    !source.contains('=>') &&
    !RegExp(r'\)\s*(async\s*)?\{').hasMatch(source);

/// Só declarações `const` no nível de cima (fora comentários e imports).
bool _onlyConstants(String source) => source
    .split('\n')
    .map((line) => line.trim())
    .where((line) => line.isNotEmpty && !line.startsWith('//'))
    .where((line) => !line.startsWith('import ') && !line.startsWith('export '))
    .every((line) => line.startsWith('const ') || !line.contains('='));
