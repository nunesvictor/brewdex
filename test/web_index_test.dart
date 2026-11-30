import 'dart:io';

import 'package:brewdex/core/theme/app_theme.dart';
import 'package:brewdex/core/theme/app_theme_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String hex(Color c) =>
    '#${c.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

void main() {
  final html = File('web/index.html').readAsStringSync();
  final light = hex(AppTheme.light().colorScheme.surface);
  final dark = hex(AppTheme.dark().colorScheme.surface);

  test('a faixa da hora e o fundo da página têm o fundo de cada tema', () {
    expect(
      html,
      contains(
        '<meta name="theme-color" media="(prefers-color-scheme: light)" '
        'content="$light">',
      ),
    );
    expect(
      html,
      contains(
        '<meta name="theme-color" media="(prefers-color-scheme: dark)" '
        'content="$dark">',
      ),
    );
    expect(html, contains('body { background-color: $light; }'));
    expect(html, contains('{ body { background-color: $dark; } }'));
    expect(
      html,
      contains(':root[data-theme="dark"] body { background-color: $dark; }'),
    );
  });

  test('o tema escolhido em Ajustes vale antes de o app carregar', () {
    // A chave do shared_preferences no localStorage leva o prefixo
    // "flutter.".
    expect(
      html,
      contains("localStorage.getItem('flutter.${PrefsThemeModeStorage.key}')"),
    );
    expect(html, contains("saved === 'dark' ? '$dark' : '$light'"));
  });

  test('o app ocupa a tela toda, atrás do relógio (viewport-fit=cover)', () {
    expect(
      html,
      contains(
        '<meta name="viewport" content="width=device-width, '
        'initial-scale=1.0, viewport-fit=cover">',
      ),
    );
  });

  group('cache offline (#34)', () {
    final sw = File('web/sw.js').readAsStringSync();
    final bootstrap = File('web/flutter_bootstrap.js').readAsStringSync();

    test('o worker é registrado só depois do primeiro quadro', () {
      expect(
        html,
        contains(
          "addEventListener('flutter-first-frame', registerServiceWorker",
        ),
      );
      expect(
        html.indexOf("register('sw.js')"),
        lessThan(html.indexOf('flutter_bootstrap.js"')),
      );
    });

    test('na primeira visita, os arquivos já baixados passam pelo worker', () {
      expect(
        html,
        contains("addEventListener('controllerchange', warmUpOfflineCache"),
      );
    });

    test('a versão do build entra no worker e no carregador', () {
      expect(sw, contains("const VERSION = '__BUILD_VERSION__';"));
      expect(bootstrap, contains("const buildVersion = '__BUILD_VERSION__';"));
      expect(bootstrap, contains(r'canvasKitBaseUrl: `${base}canvaskit/`'));
    });

    test('version.json fica fora do cache (o Pages confere por ele)', () {
      expect(sw, contains("url.pathname.endsWith('/version.json')"));
    });
  });
}
