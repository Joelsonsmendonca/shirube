import 'dart:convert';
import 'dart:io';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import 'support/content.dart';

Matcher _invalid() => throwsA(
    isA<DomainError>().having((e) => e.code, 'code', 'CATALOG_INVALID_FIELD'));

Map<String, Object?> _kanji([Map<String, Object?> extra = const {}]) =>
    <String, Object?>{
      'symbol': '山',
      'reading': 'やま',
      'on': <String>['サン'],
      'kun': <String>['やま'],
      'meanings': <String, String>{
        'en': 'mountain',
        'pt-BR': 'montanha',
        'es': 'montaña'
      },
      'mnemonics': <String, String>{
        'en': 'Three peaks.',
        'pt-BR': 'Três picos.',
        'es': 'Tres picos.'
      },
      'example': <String, Object?>{
        'written': '富士山',
        'kana': 'ふじさん',
        'meanings': <String, String>{
          'en': 'Mount Fuji',
          'pt-BR': 'monte Fuji',
          'es': 'monte Fuji'
        },
      },
      ...extra,
    };

String _file(List<Map<String, Object?>> kanji) => jsonEncode(
    <String, Object?>{'schemaVersion': 1, 'level': 'grade1', 'kanji': kanji});

void main() {
  group('StudyContentCodec.parseKanji', () {
    test('builds kanji study items grouped five per batch', () {
      final items = StudyContentCodec.parseKanji(
          _file(List<Map<String, Object?>>.generate(
              6,
              (i) => _kanji(<String, Object?>{
                    'symbol': String.fromCharCode(0x5c71 + i),
                    if (i > 0)
                      'example': <String, Object?>{
                        'written': String.fromCharCode(0x5c71 + i),
                        'kana': 'かな',
                        'meanings': <String, String>{'en': 'word'},
                      },
                  }))));
      final first = items.first;
      expect(first.id, 'ja:kanji:5c71');
      expect(first.script, 'kanji');
      expect(first.category, 'grade1');
      expect(first.kanjiVgFile, '05c71.svg');
      expect(first.meaningFor('pt-BR'), 'montanha');
      expect(first.onReadings, <String>['サン']);
      expect(first.example!.written, '富士山');
      expect(first.example!.kana, 'ふじさん');
      expect(first.example!.meaningFor('es'), 'monte Fuji');
      expect(items.map((i) => i.groupId).toSet(),
          <String>{'ja:kanji:grade1_01', 'ja:kanji:grade1_02'});
      expect(items[4].groupId, 'ja:kanji:grade1_01');
      expect(items[5].groupId, 'ja:kanji:grade1_02');
    });

    test('rejects malformed kanji entries', () {
      for (final bad in <Map<String, Object?>>[
        _kanji(<String, Object?>{'symbol': '山川'}),
        _kanji(<String, Object?>{'symbol': 'や'}),
        _kanji(<String, Object?>{'reading': 'ヤマ'}),
        _kanji(<String, Object?>{
          'on': <String>['さん']
        }),
        _kanji(<String, Object?>{
          'kun': <String>['ヤマ']
        }),
        _kanji(<String, Object?>{'on': <String>[], 'kun': <String>[]}),
        _kanji(<String, Object?>{
          'meanings': <String, String>{'pt-BR': 'x'}
        }),
        _kanji(<String, Object?>{
          'example': <String, Object?>{
            'written': '川',
            'kana': 'かわ',
            'meanings': <String, String>{'en': 'river'},
          },
        }),
        _kanji(<String, Object?>{
          'example': <String, Object?>{
            'written': '山',
            'kana': '山',
            'meanings': <String, String>{'en': 'mountain'},
          },
        }),
      ]) {
        expect(() => StudyContentCodec.parseKanji(_file([bad])), _invalid(),
            reason: '$bad');
      }
      expect(() => StudyContentCodec.parseKanji(_file([_kanji(), _kanji()])),
          _invalid());
      expect(
          () => StudyContentCodec.parseKanji(_file([
                _kanji(<String, Object?>{'strokes': 3})
              ])),
          throwsA(isA<DomainError>()
              .having((e) => e.code, 'code', 'CATALOG_UNKNOWN_FIELD')));
    });
  });

  test('kun readings show their okurigana in parentheses', () {
    expect(StudyItem.displayKun('おお.きい'), 'おお(きい)');
    expect(StudyItem.displayKun('やま'), 'やま');
  });

  group('shipped grade 1 kanji', () {
    final content = loadTestContent();

    test('each example is written only with kana the app teaches', () {
      final kana =
          JapaneseKanaCatalog.build().items.map((i) => i.symbol).toSet();
      for (final item in content.kanji) {
        expect(
            MiniWordUnlocker.isWordUnlocked(item.example!.kana, kana), isTrue,
            reason: '${item.symbol} ${item.example!.kana}');
      }
    });

    test('are the 80 first-grade and 30 N5 kanji in 22 batches of five', () {
      expect(content.kanji, hasLength(110));
      expect(content.kanjiBatches, hasLength(22));
      for (final batch in content.kanjiBatches) {
        expect(batch.itemIds, hasLength(5), reason: batch.id);
        expect(batch.script, 'kanji');
      }
    });

    test('each has a KanjiVG stroke file and text in pt-BR, en and es', () {
      for (final item in content.kanji) {
        final svg = File('assets/kanjivg/${item.kanjiVgFile}');
        expect(svg.existsSync(), isTrue, reason: item.symbol);
        expect(
            KanjiVgParser.parseSvg(svg.readAsStringSync()).strokes, isNotEmpty,
            reason: item.symbol);
        for (final locale in <String>['pt-BR', 'en', 'es']) {
          expect(item.meanings[locale], isNotNull, reason: item.symbol);
          expect(item.mnemonics[locale], isNotNull, reason: item.symbol);
          expect(item.example!.meanings[locale], isNotNull,
              reason: item.symbol);
        }
      }
    });

    test('come after every kana batch, so they open only after the kana', () {
      final catalog = content.extendCatalog(JapaneseKanaCatalog.build());
      final scripts = catalog.batches.map((StudyBatch b) => b.script).toList();
      expect(scripts.indexOf('kanji'),
          greaterThan(scripts.lastIndexOf('katakana')));
      expect(scripts.indexOf('kanji'),
          greaterThan(scripts.lastIndexOf('hiragana')));
      expect(catalog.items.where((StudyItem i) => i.script == 'kanji'),
          hasLength(110));
    });
  });

  test('an Anki kanji card carries the meaning with the mnemonic', () {
    final item = StudyContentCodec.parseKanji(_file([_kanji()])).single;
    final note = AnkiExportCodec.buildNotesForItems(
            items: <StudyItem>[item], locale: 'pt-BR')
        .single;
    expect(note.mnemonic, 'montanha — Três picos.');
    final kana = JapaneseKanaCatalog.build().items.first;
    final kanaNote = AnkiExportCodec.buildNotesForItems(
            items: <StudyItem>[kana], locale: 'pt-BR')
        .single;
    expect(kanaNote.mnemonic, kana.mnemonicFor('pt-BR'));
  });
}
