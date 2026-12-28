import 'package:brewdex/core/platform/native.dart' as native;
import 'package:brewdex/core/platform/screen.dart';
import 'package:brewdex/core/web/browser.dart' as browser;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a tela acesa vem da página no PWA e do sistema no iPhone', () {
    expect(screenKeeper(web: true), same(browser.keepScreenOn));
    expect(screenKeeper(web: false), same(native.keepScreenOn));
  });
}
