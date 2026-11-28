import 'package:brewdex/core/config/app_version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sem APP_VERSION (flutter run, testes), a versão é "dev"', () {
    expect(appVersion, 'dev');
  });
}
