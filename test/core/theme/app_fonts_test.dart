import 'package:brewdex/core/theme/app_fonts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('números com a serifa, no peso dela', () {
    final style = AppFonts.numbers(const TextStyle(fontSize: 16));

    expect(style?.fontFamily, AppFonts.serif);
    expect(style?.fontWeight, FontWeight.w600);
    expect(style?.fontSize, 16);
    expect(AppFonts.numbers(null), isNull);
  });

  test('as licenças das duas fontes', () async {
    final entries = await AppFonts.licenses().toList();

    expect(entries.map((e) => e.packages.single), ['Fraunces', 'Inter']);
    for (final entry in entries) {
      expect(
        entry.paragraphs.map((p) => p.text).join(' '),
        contains('SIL OPEN FONT LICENSE'),
      );
    }
  });

  test('registra as licenças', () async {
    AppFonts.registerLicenses();

    final packages = await LicenseRegistry.licenses
        .expand((e) => e.packages)
        .toList();
    expect(packages, containsAll(['Fraunces', 'Inter']));
  });
}
