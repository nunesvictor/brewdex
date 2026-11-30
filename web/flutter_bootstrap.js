{{flutter_js}}
{{flutter_build_config}}

// Versão do build, para o cache offline (#34, como no iShinyDex).
//
// O Flutter gera sempre os mesmos nomes (main.dart.js, assets/...). No build
// do Pages (tool/build_pages.sh), __BUILD_VERSION__ vira um hash do build, e
// o app passa a ser carregado de v/<hash>/: o endereço muda a cada versão, e
// o service worker (sw.js) pode guardar esses arquivos para sempre. Fora
// dele (flutter run, testes) o marcador não é trocado e o app carrega como
// no template padrão.
const buildVersion = '__BUILD_VERSION__';

if (buildVersion.startsWith('__')) {
  // Sem versão: a chamada do template padrão. Passar um `config`, mesmo
  // vazio, trava o app no modo debug (flutter run).
  _flutter.loader.load();
} else {
  const base = `v/${buildVersion}/`;
  _flutter.loader.load({
    config: {
      entrypointBaseUrl: base,
      assetBase: base,
      // O motor (canvaskit/, skwasm) também vem de v/<hash>/: fora dele, o
      // endereço seria o mesmo em toda versão, e o worker da versão anterior
      // devolveria o motor antigo do cache (iShinyDex #404).
      canvasKitBaseUrl: `${base}canvaskit/`,
    },
  });
}
