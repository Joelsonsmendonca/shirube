import 'dart:convert';

import 'package:meta/meta.dart';

import '../catalog/models.dart';
import '../errors/domain_error.dart';

@immutable
class AnkiNoteDraft {
  const AnkiNoteDraft({
    required this.itemId,
    required this.front,
    required this.reading,
    required this.mnemonic,
    required this.deckName,
    required this.uniqueTag,
  });

  final String itemId;
  final String front;
  final String reading;
  final String mnemonic;
  final String deckName;
  final String uniqueTag;

  String get backText => mnemonic.isEmpty ? reading : '$reading — $mnemonic';
}

@immutable
class AnkiConnectImportResult {
  const AnkiConnectImportResult({
    required this.addedCount,
    required this.duplicateCount,
  });

  final int addedCount;
  final int duplicateCount;
}

/// Pure codec building idempotent Anki notes for AnkiDroid, AnkiConnect, and offline TSV export.
class AnkiExportCodec {
  static const String defaultDeckName = 'Shirube::Japanese';
  static const String defaultModelName = 'Basic';
  static const Duration ankiConnectTimeout = Duration(seconds: 5);

  static String uniqueTagForItem(String itemId) {
    final sanitized = itemId.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_');
    return 'shirube_$sanitized';
  }

  static List<AnkiNoteDraft> buildNotesForItems({
    required List<StudyItem> items,
    required String locale,
    Map<String, String> customMnemonics = const <String, String>{},
    Set<String> alreadyExportedIds = const <String>{},
    String deckName = defaultDeckName,
  }) {
    final drafts = <AnkiNoteDraft>[];
    for (final item in items) {
      if (alreadyExportedIds.contains(item.id)) continue;
      final custom = customMnemonics[item.id];
      final story = (custom != null && custom.trim().isNotEmpty)
          ? custom.trim()
          : item.mnemonicFor(locale);
      // A kanji reading alone is ambiguous (ひ is both 日 and 火), so the
      // card back leads with the meaning.
      final meaning = item.meaningFor(locale);
      final mnemonic = meaning == null ? story : '$meaning — $story';
      drafts.add(
        AnkiNoteDraft(
          itemId: item.id,
          front: item.symbol,
          reading: item.reading,
          mnemonic: mnemonic,
          deckName: deckName,
          uniqueTag: uniqueTagForItem(item.id),
        ),
      );
    }
    return drafts;
  }

  static List<AnkiNoteDraft> buildNotesForWords({
    required List<WordEntry> words,
    required String locale,
    Set<String> alreadyExportedIds = const <String>{},
    String deckName = defaultDeckName,
  }) {
    final drafts = <AnkiNoteDraft>[];
    for (final word in words) {
      if (alreadyExportedIds.contains(word.id)) continue;
      drafts.add(
        AnkiNoteDraft(
          itemId: word.id,
          front: word.text,
          reading: word.kana ?? word.reading,
          mnemonic: _wordContext(word, locale),
          deckName: deckName,
          uniqueTag: uniqueTagForItem(word.id),
        ),
      );
    }
    return drafts;
  }

  static String _wordContext(WordEntry word, String locale) {
    final translation = word.translationFor(locale);
    final example = word.example?.sentence;
    if (example == null || example.trim().isEmpty) return translation;
    return '$translation — $example';
  }

  static String encodeTsv(
    List<AnkiNoteDraft> notes, {
    String deckName = defaultDeckName,
  }) {
    final buf = StringBuffer()
      ..writeln('#separator:tab')
      ..writeln('#html:false')
      ..writeln('#deck:$deckName')
      ..writeln('#tags column:4');
    for (final note in notes) {
      final f = _cleanTsvCell(note.front);
      final r = _cleanTsvCell(note.reading);
      final m = _cleanTsvCell(note.mnemonic);
      final tag = _cleanTsvCell('shirube ${note.uniqueTag}');
      buf.writeln('$f\t$r\t$m\t$tag');
    }
    return buf.toString();
  }

  static String buildAnkiConnectCreateDeckRequest({
    String deckName = defaultDeckName,
  }) {
    return jsonEncode(<String, Object?>{
      'action': 'createDeck',
      'version': 6,
      'params': <String, Object?>{'deck': deckName},
    });
  }

  static String buildAnkiConnectAddNotesRequest(List<AnkiNoteDraft> notes) {
    return jsonEncode(<String, Object?>{
      'action': 'addNotes',
      'version': 6,
      'params': <String, Object?>{
        'notes': notes
            .map(
              (n) => <String, Object?>{
                'deckName': n.deckName,
                'modelName': defaultModelName,
                'fields': <String, String>{
                  'Front': n.front,
                  'Back': n.backText,
                },
                'options': <String, Object?>{
                  'allowDuplicate': false,
                  'duplicateScope': 'deck',
                },
                'tags': <String>['shirube', n.uniqueTag],
              },
            )
            .toList(),
      },
    });
  }

  static AnkiConnectImportResult parseAnkiConnectAddNotesResponse(
      String rawJson) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException {
      throw const DomainError('ANKI_CONNECT_INVALID_RESPONSE');
    }
    if (decoded is! Map<String, Object?>) {
      throw const DomainError('ANKI_CONNECT_INVALID_RESPONSE');
    }
    final err = decoded['error'];
    if (err != null) {
      throw const DomainError('ANKI_CONNECT_ERROR');
    }
    final result = decoded['result'];
    if (result is! List<Object?>) {
      throw const DomainError('ANKI_CONNECT_INVALID_RESPONSE');
    }
    var added = 0;
    var dup = 0;
    for (final entry in result) {
      if (entry is int) {
        added += 1;
      } else {
        dup += 1;
      }
    }
    return AnkiConnectImportResult(addedCount: added, duplicateCount: dup);
  }

  static String _cleanTsvCell(String raw) {
    return raw
        .replaceAll(RegExp(r'[\r\n\t]+'), ' ')
        .replaceAll(RegExp(r' {2,}'), ' ')
        .trim();
  }
}
