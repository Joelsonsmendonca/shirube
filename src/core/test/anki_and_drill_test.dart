import 'dart:convert';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

void main() {
  group('AnkiExportCodec', () {
    test(
        'builds idempotent notes, filters already exported IDs, and encodes clean TSV',
        () {
      final catalog = JapaneseKanaCatalog.build();
      final itemA = catalog.items.firstWhere((i) => i.id == 'ja:hiragana:a');
      final itemI = catalog.items.firstWhere((i) => i.id == 'ja:hiragana:i');

      final notes = AnkiExportCodec.buildNotesForItems(
        items: <StudyItem>[itemA, itemI],
        locale: 'pt-BR',
        customMnemonics: const <String, String>{
          'ja:hiragana:a': 'Linha 1\nLinha 2\tcom tab',
        },
        alreadyExportedIds: const <String>{'ja:hiragana:i'},
      );

      expect(notes.length, equals(1));
      expect(notes.first.itemId, equals('ja:hiragana:a'));
      expect(notes.first.front, equals('あ'));
      expect(notes.first.uniqueTag, equals('shirube_ja_hiragana_a'));

      final tsv = AnkiExportCodec.encodeTsv(notes);
      expect(tsv, contains('#separator:tab'));
      expect(tsv, contains('#deck:${AnkiExportCodec.defaultDeckName}'));
      // Embedded tabs/newlines inside mnemonic must be sanitized so TSV rows never break.
      final dataLines = tsv
          .split('\n')
          .where((l) => l.isNotEmpty && !l.startsWith('#'))
          .toList();
      expect(dataLines.length, equals(1));
      expect(dataLines.first.split('\t').length, equals(4));
      expect(dataLines.first, isNot(contains('Linha 1\nLinha 2')));
    });

    test(
        'builds valid AnkiConnect v6 addNotes payload and validates responses strictly',
        () {
      final note = const AnkiNoteDraft(
        itemId: 'ja:hiragana:a',
        front: 'あ',
        reading: 'a',
        mnemonic: 'Cursive a loop',
        deckName: AnkiExportCodec.defaultDeckName,
        uniqueTag: 'shirube_ja_hiragana_a',
      );
      final reqJson = AnkiExportCodec.buildAnkiConnectAddNotesRequest(
          <AnkiNoteDraft>[note]);
      final decoded = jsonDecode(reqJson) as Map<String, Object?>;
      expect(decoded['action'], equals('addNotes'));
      expect(decoded['version'], equals(6));

      final added = AnkiExportCodec.parseAnkiConnectAddNotesResponse(
        '{"result":[1700000123456,null],"error":null}',
      );
      expect(added.addedCount, equals(1));
      expect(added.duplicateCount, equals(1));

      expect(
        () => AnkiExportCodec.parseAnkiConnectAddNotesResponse(
          '{"result":null,"error":"deck not found"}',
        ),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'ANKI_CONNECT_ERROR')),
      );
    });
  });

  group('ConfusablePairsDrill', () {
    test(
        'generates deterministic drill questions with valid choices including the target',
        () {
      final catalog = JapaneseKanaCatalog.build();
      final questions = ConfusablePairsDrill.buildRound(
        catalog: catalog,
        maxQuestions: 10,
        seed: 42,
      );

      expect(questions.length, equals(10));
      for (final q in questions) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.options.map((o) => o.id), contains(q.target.id));
        // All options in a question must be distinct characters.
        expect(q.options.map((o) => o.id).toSet().length,
            equals(q.options.length));
      }

      // Deterministic across runs with the same seed.
      final second = ConfusablePairsDrill.buildRound(
        catalog: catalog,
        maxQuestions: 10,
        seed: 42,
      );
      expect(
        questions.map((q) => q.target.id).toList(),
        equals(second.map((q) => q.target.id).toList()),
      );
    });
  });
}
