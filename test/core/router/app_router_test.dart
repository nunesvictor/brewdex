import 'package:brewdex/core/router/app_router.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/helpers.dart';

void main() {
  test('começa na tela inicial', () {
    final router = createContainer().read(routerProvider);

    expect(router.routeInformationProvider.value.uri.path, Routes.home);
  });
}
