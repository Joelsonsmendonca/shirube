import 'dart:typed_data';

/// The characters a TrueType font draws, read from its format 4 cmap
/// subtable (Windows Unicode BMP), the one fontTools keeps when subsetting.
Set<int> fontCharacters(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final tables = data.getUint16(4);
  var cmap = -1;
  for (var i = 0; i < tables; i++) {
    final record = 12 + i * 16;
    if (String.fromCharCodes(bytes, record, record + 4) == 'cmap') {
      cmap = data.getUint32(record + 8);
    }
  }
  if (cmap < 0) throw StateError('No cmap table.');
  final subtables = data.getUint16(cmap + 2);
  for (var i = 0; i < subtables; i++) {
    final record = cmap + 4 + i * 8;
    final platform = data.getUint16(record);
    final encoding = data.getUint16(record + 2);
    final offset = cmap + data.getUint32(record + 4);
    if (platform == 3 && encoding == 1 && data.getUint16(offset) == 4) {
      return _format4(data, offset);
    }
  }
  throw StateError('No format 4 Unicode cmap.');
}

Set<int> _format4(ByteData data, int at) {
  final segments = data.getUint16(at + 6) ~/ 2;
  final ends = at + 14;
  final starts = ends + segments * 2 + 2;
  final deltas = starts + segments * 2;
  final rangeOffsets = deltas + segments * 2;
  final chars = <int>{};
  for (var s = 0; s < segments; s++) {
    final end = data.getUint16(ends + s * 2);
    final start = data.getUint16(starts + s * 2);
    final delta = data.getUint16(deltas + s * 2);
    final rangeOffset = data.getUint16(rangeOffsets + s * 2);
    for (var c = start; c <= end && c != 0xFFFF; c++) {
      var glyph = 0;
      if (rangeOffset == 0) {
        glyph = (c + delta) & 0xFFFF;
      } else {
        final g = data
            .getUint16(rangeOffsets + s * 2 + rangeOffset + (c - start) * 2);
        if (g != 0) glyph = (g + delta) & 0xFFFF;
      }
      if (glyph != 0) chars.add(c);
    }
  }
  return chars;
}
