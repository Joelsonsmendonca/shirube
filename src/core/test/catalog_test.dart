import 'dart:io';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import 'support/content.dart';

void main() {
  group('Language- and script-agnostic Kana catalog', () {
    final catalog = JapaneseKanaCatalog.build();

    test(
        'contains all 46 basic Hiragana, 46 basic Katakana, Dakuten, Yoon, and Confusable Pairs',
        () {
      final basicHiragana = catalog.items
          .where((i) =>
              i.language == 'ja' &&
              i.script == 'hiragana' &&
              i.category == 'basic')
          .toList();
      final basicKatakana = catalog.items
          .where((i) =>
              i.language == 'ja' &&
              i.script == 'katakana' &&
              i.category == 'basic')
          .toList();
      final dakuten =
          catalog.items.where((i) => i.category == 'dakuten').toList();
      final yoon = catalog.items.where((i) => i.category == 'yoon').toList();

      expect(basicHiragana.length, equals(46));
      expect(basicKatakana.length, equals(46));
      expect(dakuten.length, greaterThanOrEqualTo(50));
      expect(yoon.length, greaterThanOrEqualTo(66));
      expect(catalog.confusablePairs, isNotEmpty);

      // Every basic Kana maps to an actual embedded KanjiVG SVG file.
      for (final item in <StudyItem>[...basicHiragana, ...basicKatakana]) {
        expect(item.kanjiVgFile, isNotNull);
        final svgFile = File('assets/kanjivg/${item.kanjiVgFile}');
        expect(svgFile.existsSync(), isTrue,
            reason: 'Missing SVG for ${item.symbol}');
        expect(item.mnemonicFor('en'), isNotEmpty);
        expect(item.mnemonicFor('pt-BR'), isNotEmpty);
        expect(item.mnemonicFor('es'), isNotEmpty);
      }
    });

    test(
        'organizes learning into 3-5 character batches while allowing manual jump/skip',
        () {
      final basicBatches =
          catalog.batches.where((b) => b.category == 'basic').toList();
      expect(basicBatches, isNotEmpty);
      for (final batch in basicBatches) {
        expect(batch.itemIds.length, inInclusiveRange(3, 5));
      }

      // Learner can unlock/jump straight to Katakana without finishing Hiragana.
      final katakanaFirst =
          catalog.batches.firstWhere((b) => b.script == 'katakana');
      final progress =
          BatchProgress(unlockedBatchIds: <String>{katakanaFirst.id});
      expect(progress.isUnlocked(katakanaFirst.id), isTrue);
    });
  });

  group('Dynamic MiniWordUnlocker (language-agnostic)', () {
    final words = loadTestContent().words;

    test('unlocks real words right after the first vowel batch あいうえお', () {
      final unlocked = MiniWordUnlocker.unlockableWords(
        words: words,
        knownSymbols: const <String>{'あ', 'い', 'う', 'え', 'お'},
      );
      final texts = unlocked.map((w) => w.text).toSet();

      expect(texts, containsAll(<String>['あい', 'うえ', 'あお']));
      expect(texts, isNot(contains('あか'))); // requires か
      expect(texts, isNot(contains('すし'))); // requires す, し
    });

    test(
        'unlocks additional words dynamically even when learner skips intermediate batches',
        () {
      // Learner skipped k-row and learned vowels + s-row directly.
      final unlocked = MiniWordUnlocker.unlockableWords(
        words: words,
        knownSymbols: const <String>{
          'あ',
          'い',
          'う',
          'え',
          'お',
          'さ',
          'し',
          'す',
          'せ',
          'そ'
        },
      );
      final texts = unlocked.map((w) => w.text).toSet();

      expect(texts, containsAll(<String>['あい', 'すし', 'うし', 'あさ']));
      expect(texts, isNot(contains('あか')));
    });

    test(
        'works identically for non-Japanese language packs (e.g. Korean Hangul)',
        () {
      const koreanWords = <WordEntry>[
        WordEntry(
          id: 'ko:word:ai',
          language: 'ko',
          script: 'hangul',
          text: '아이',
          reading: 'a-i',
          translations: <String, String>{
            'en': 'child',
            'pt-BR': 'criança',
            'es': 'niño'
          },
        ),
        WordEntry(
          id: 'ko:word:uyu',
          language: 'ko',
          script: 'hangul',
          text: '우유',
          reading: 'u-yu',
          translations: <String, String>{
            'en': 'milk',
            'pt-BR': 'leite',
            'es': 'leche'
          },
        ),
      ];

      final unlocked = MiniWordUnlocker.unlockableWords(
        words: koreanWords,
        knownSymbols: const <String>{'아', '이'},
      );
      expect(unlocked.map((w) => w.id), equals(<String>['ko:word:ai']));
    });
  });

  group('Zero-beginner offline grammar catalog (Pre-N5 / Early N5)', () {
    final lessons = loadTestContent().lessons;

    test(
        'provides 20 structured offline lessons in order with trilingual support and FSRS drills',
        () {
      expect(lessons.length, 20);
      expect(lessons.map((l) => l.order),
          orderedEquals(List<int>.generate(20, (i) => i + 1)));
      expect(lessons.map((l) => l.id).toSet().length, lessons.length);

      final ids = <String>{};
      for (final lesson in lessons) {
        expect(ids.add(lesson.id), isTrue,
            reason: 'Duplicate lesson id ${lesson.id}');
        expect(lesson.language, equals('ja'));
        expect(lesson.titleFor('en'), isNotEmpty);
        expect(lesson.titleFor('pt-BR'), isNotEmpty);
        expect(lesson.titleFor('es'), isNotEmpty);
        expect(lesson.steps, isNotEmpty);
        for (final step in lesson.steps) {
          expect(step.bodyFor('en'), isNotEmpty);
          expect(step.bodyFor('pt-BR'), isNotEmpty);
          expect(step.bodyFor('es'), isNotEmpty);
        }
        expect(lesson.examples.length, greaterThanOrEqualTo(2));
        for (final example in lesson.examples) {
          expect(example.tokens, isNotEmpty);
          expect(example.translationFor('pt-BR'), isNotEmpty);
        }
        expect(lesson.exercises, isNotEmpty);
        for (final exercise in lesson.exercises) {
          expect(exercise.srsItemId, startsWith('${lesson.id}:'));
        }
      }
    });
  });
}
