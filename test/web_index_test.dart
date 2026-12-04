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

  group('splash do carregamento (#72)', () {
    final l = AppTheme.light().colorScheme;
    final d = AppTheme.dark().colorScheme;

    test('nas cores da paleta, no claro e no escuro', () {
      expect(html, contains('color: ${hex(l.onSurface)}; opacity: 0;'));
      expect(
        html,
        contains('margin-top: 8px; background: ${hex(l.primaryContainer)};'),
      );
      expect(
        html,
        contains('border-radius: 2px; background: ${hex(l.primary)};'),
      );
      expect(html, contains('#splash { color: ${hex(d.onSurface)}; }'));
      expect(
        html,
        contains('.splash-track { background: ${hex(d.primaryContainer)}; }'),
      );
      expect(html, contains('.splash-bar { background: ${hex(d.primary)}; }'));
      expect(
        html,
        contains(
          ':root[data-theme="dark"] .splash-bar { background: ${hex(d.primary)}; }',
        ),
      );
    });

    test('só aparece depois de meio segundo', () {
      expect(html, contains('animation: splash-in 200ms ease 450ms forwards;'));
    });

    test('some no primeiro quadro; depois de 15 s, oferece recarregar', () {
      expect(html, contains('<div id="splash" aria-hidden="true">'));
      expect(
        html,
        contains("window.addEventListener('flutter-first-frame', () => {"),
      );
      expect(html, contains('splash.remove()'));
      expect(html, contains('}, 15000);'));
      expect(html, contains('onclick="location.reload()"'));
    });

    test('em português num aparelho em português', () {
      expect(
        html,
        contains("navigator.language?.toLowerCase().startsWith('pt')"),
      );
      expect(html, contains('data-pt="Está demorando mais que o normal."'));
      expect(html, contains('data-pt="Recarregar">Reload</button>'));
    });
  });
}
