import 'dart:io';

import 'package:flutter/services.dart';

/// The test font draws every glyph as a full square, which wraps Latin text
/// about twice as early as on a device; layout checks need the real fonts.
Future<void> loadAppFonts() async {
  for (final family in <String>['NotoSansJP', 'NotoSerifJP']) {
    final bytes = File('assets/fonts/$family.ttf').readAsBytesSync();
    await (FontLoader(family)
          ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes))))
        .load();
  }
}
