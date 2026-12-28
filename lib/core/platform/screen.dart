import 'package:brewdex/core/platform/native.dart' as native;
import 'package:brewdex/core/web/browser.dart' as browser;
import 'package:flutter/foundation.dart';

/// A tela acesa do cronômetro: no PWA, o Wake Lock da página; no app do
/// iPhone (#193), o `wakelock_plus`. Como no modo foco do iShinyDex.
void Function({required bool on}) screenKeeper({bool web = kIsWeb}) =>
    web ? browser.keepScreenOn : native.keepScreenOn;
