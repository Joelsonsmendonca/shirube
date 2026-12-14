import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Reads the OpenType/TrueType `cmap` table (formats 4 and 12) directly in
/// pure Dart so CI proves every kanji and kana shipped in the catalog exists
/// in both bundled fonts without needing external binaries.
Set<int> _readFontCodepoints(File file) {
  final bytes = file.readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  final numTables = data.getUint16(4);

  int? cmapOffset;
  for (var i = 0; i < numTables; i++) {
    final entryOffset = 12 + i * 16;
    final tag =
        String.fromCharCodes(bytes.sublist(entryOffset, entryOffset + 4));
    if (tag == 'cmap') {
      cmapOffset = data.getUint32(entryOffset + 8);
      break;
    }
  }
  if (cmapOffset == null) {
    throw StateError('Missing cmap table in ${file.path}');
  }

  final subtableCount = data.getUint16(cmapOffset + 2);
  final codepoints = <int>{};
  for (var i = 0; i < subtableCount; i++) {
    final rec = cmapOffset + 4 + i * 8;
    final platformId = data.getUint16(rec);
    final encodingId = data.getUint16(rec + 2);
    final subOffset = cmapOffset + data.getUint32(rec + 4);
    final isUnicode = platformId == 0 ||
        (platformId == 3 && (encodingId == 1 || encodingId == 10));
    if (!isUnicode) continue;

    final format = data.getUint16(subOffset);
    if (format == 4) {
      final segCount = data.getUint16(subOffset + 6) ~/ 2;
      final endCodesStart = subOffset + 14;
      final startCodesStart = endCodesStart + segCount * 2 + 2;
      for (var s = 0; s < segCount; s++) {
        final start = data.getUint16(startCodesStart + s * 2);
        final end = data.getUint16(endCodesStart + s * 2);
        if (start == 0xFFFF && end == 0xFFFF) continue;
        for (var cp = start; cp <= end; cp++) {
          codepoints.add(cp);
        }
      }
    } else if (format == 12) {
      final numGroups = data.getUint32(subOffset + 12);
      for (var g = 0; g < numGroups; g++) {
        final grp = subOffset + 16 + g * 12;
        final start = data.getUint32(grp);
        final end = data.getUint32(grp + 4);
        for (var cp = start; cp <= end; cp++) {
          codepoints.add(cp);
        }
      }
    }
  }
  return codepoints;
}

void main() {
  test(
      'both bundled Japanese fonts contain every kanji and kana in the catalog',
      () {
    final catalogDir = Directory('../core/assets/catalog');
    expect(catalogDir.existsSync(), isTrue);

    final required = <int>{};
    for (final entity in catalogDir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      for (final rune in entity.readAsStringSync().runes) {
        final isJp = (rune >= 0x3041 && rune <= 0x3096) ||
            (rune >= 0x30A1 && rune <= 0x30FA) ||
            rune == 0x30FC ||
            rune == 0x3005 ||
            (rune >= 0x3400 && rune <= 0x4DBF) ||
            (rune >= 0x4E00 && rune <= 0x9FFF);
        if (isJp) required.add(rune);
      }
    }
    expect(required, isNotEmpty);

    for (final name in const <String>['NotoSansJP.ttf', 'NotoSerifJP.ttf']) {
      final fontFile = File('assets/fonts/$name');
      expect(fontFile.existsSync(), isTrue, reason: name);
      final covered = _readFontCodepoints(fontFile);
      final missing = required
          .where((cp) => !covered.contains(cp))
          .map(String.fromCharCode)
          .toList()
        ..sort();
      expect(
        missing,
        isEmpty,
        reason:
            '$name is missing ${missing.length} catalog glyphs: ${missing.join()}',
      );
    }
  });
}
