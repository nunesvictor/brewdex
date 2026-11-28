import 'package:brewdex/core/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('resolveLocale', () {
    test('português (de qualquer país) vira pt-BR', () {
      expect(resolveLocale(const [Locale('pt', 'PT')]), portuguese);
    });

    test('vale o primeiro idioma conhecido, na ordem do aparelho', () {
      expect(
        resolveLocale(const [Locale('de'), Locale('en', 'US'), portuguese]),
        english,
      );
      expect(resolveLocale(const [Locale('fr'), portuguese]), portuguese);
    });

    test('sem idioma conhecido, ou sem lista, fica em inglês', () {
      expect(resolveLocale(const [Locale('ja')]), english);
      expect(resolveLocale(null), english);
    });
  });

  testWidgets('context.l10n traz os textos do idioma da tela', (tester) async {
    late AppLocalizations l10n;
    await tester.pumpWidget(
      MaterialApp(
        locale: portuguese,
        supportedLocales: supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: Builder(
          builder: (context) {
            l10n = context.l10n;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(l10n.localeName, 'pt');
  });
}
