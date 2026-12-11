import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

WordEntry _word(
  String slug,
  String text,
  String meaning, {
  String? sentence,
}) =>
    WordEntry(
      id: 'ja:word:$slug',
      language: 'ja',
      script: 'hiragana',
      text: text,
      reading: slug,
      translations: <String, String>{
        'en': meaning,
        'pt-BR': meaning,
        'es': meaning,
      },
      example: sentence == null
          ? null
          : WordExample(
              sentence: sentence,
              reading: slug,
              translations: <String, String>{
                'en': 'Example $meaning',
                'pt-BR': 'Exemplo $meaning',
                'es': 'Ejemplo $meaning',
              },
              audio: 'w_$slug',
            ),
    );

void main() {
  final neko = _word('neko', 'ねこ', 'cat', sentence: 'ねこ が います。');
  final inu = _word('inu', 'いぬ', 'dog', sentence: 'いぬ が います。');
  final kyou = _word('kyou', 'きょう', 'today', sentence: 'きょう は あつい です。');
  final me = _word('me', 'め', 'eye', sentence: 'め が おおきい です。');
  final aoi = _word('aoi', 'あおい', 'blue', sentence: 'あおい そら です。');
  final aka = _word('aka', 'あか', 'red', sentence: 'あか が すき です。');
  final pool = <WordEntry>[neko, inu, kyou, me, aoi, aka];

  group('KanaMoraLookup', () {
    final catalog = JapaneseKanaCatalog.build();
    final lookup = KanaMoraLookup(catalog);

    test('resolves basic, dakuten, yoon and katakana morae to audio readings',
        () {
      expect(lookup.readingForMora('あ'), 'a');
      expect(lookup.readingForMora('が'), 'ga');
      expect(lookup.readingForMora('きょ'), 'kyo');
      expect(lookup.readingForMora('シャ'), 'sha');
      expect(lookup.studyItemForMora('きょ')?.kanjiVgFile, isNotNull);
      expect(lookup.studyItemForMora('きょ')?.kanjiVgSmallFile, isNotNull);
    });

    test('returns null cleanly for non-audio signs like small tsu and dash',
        () {
      expect(lookup.readingForMora('っ'), isNull);
      expect(lookup.readingForMora('ー'), isNull);
      expect(lookup.readingForMora(''), isNull);
      expect(lookup.studyItemForMora('っ'), isNull);
    });

    test('identifies kanas where printed serif differs from handwritten form',
        () {
      for (final symbol in <String>[
        'き',
        'さ',
        'り',
        'ふ',
        'そ',
        'や',
        'も',
        'ぎ',
        'ざ'
      ]) {
        expect(KanaMoraLookup.hasPrintedVariantDifference(symbol), isTrue,
            reason: '$symbol differs between NotoSerifJP and KanjiVG');
      }
      expect(KanaMoraLookup.hasPrintedVariantDifference('あ'), isFalse);
      expect(KanaMoraLookup.hasPrintedVariantDifference('く'), isFalse);
    });
  });

  group('WordPracticeSession.singleWord', () {
    test('creates 4-step cycle: explore -> listen -> build -> context', () {
      final session = WordPracticeSession.singleWord(neko, pool: pool);
      expect(session.total, 4);
      expect(session.current, isA<WordExploreStep>());

      session.next();
      final s1 = session.current as WordDrillStep;
      expect(s1.drill.kind, WordDrillKind.listen);
      session.answer(correct: true);
      expect(session.justCompletedWord, isNull);
      session.next();

      final s2 = session.current as WordDrillStep;
      expect(s2.drill.kind, WordDrillKind.build);
      session.answer(correct: true);
      expect(session.justCompletedWord, isNull);
      session.next();

      final s3 = session.current as WordDrillStep;
      expect(s3.drill.kind, WordDrillKind.context);
      final choose = s3.drill.exercise as ChooseExercise;
      expect(choose.sentence, '＿＿ が います。');
      expect(choose.answer, 'ねこ');
      expect(choose.options, contains('ねこ'));
      expect(choose.options.toSet().length, choose.options.length);

      session.answer(correct: true);
      expect(session.justCompletedWord?.id, neko.id);
      expect(session.hadMistakeForWord(neko.id), isFalse);
      session.next();
      expect(session.finished, isTrue);
    });

    test('skips build step for 1-mora words (3-step cycle)', () {
      final session = WordPracticeSession.singleWord(me, pool: pool);
      expect(session.total, 3);
      session.next();
      expect(
          (session.current as WordDrillStep).drill.kind, WordDrillKind.listen);
      session.answer(correct: true);
      session.next();
      expect(
          (session.current as WordDrillStep).drill.kind, WordDrillKind.context);
    });

    test('re-queues missed steps and only completes word after retry succeeds',
        () {
      final session = WordPracticeSession.singleWord(me, pool: pool);
      session.next(); // listen
      session.answer(correct: false);
      expect(session.justCompletedWord, isNull);
      expect(session.total, 4); // original 3 + 1 retry
      session.next();

      // context
      session.answer(correct: true);
      // Not complete yet because listen retry is still queued!
      expect(session.justCompletedWord, isNull);
      session.next();

      // retry of listen
      expect(session.isRetry, isTrue);
      session.answer(correct: true);
      expect(session.justCompletedWord?.id, me.id);
      expect(session.hadMistakeForWord(me.id), isTrue);
    });

    test('handles tiny unlocked pool (<3 words) using fallbackPool safely', () {
      final tinyPool = <WordEntry>[neko];
      final session = WordPracticeSession.singleWord(
        neko,
        pool: tinyPool,
        fallbackPool: pool,
      );
      session.next();
      final listen =
          (session.current as WordDrillStep).drill.exercise as MeaningExercise;
      expect(listen.options, hasLength(3));
      expect(listen.options.map((o) => o['en']).toSet(), hasLength(3));
    });

    test('falls back to read drill when word has no matching example sentence',
        () {
      final noEx = _word('ie', 'いえ', 'house');
      final session = WordPracticeSession.singleWord(noEx, pool: pool);
      session.next(); // listen
      session.answer(correct: true);
      session.next(); // build
      session.answer(correct: true);
      session.next(); // context fallback -> read
      expect((session.current as WordDrillStep).drill.kind, WordDrillKind.read);
    });
  });

  group('WordPracticeSession.quickSession', () {
    test('caps at 5 words and interleaves listen, build, context rounds', () {
      final session = WordPracticeSession.quickSession(pool, pool: pool);
      expect(session.targetWords, hasLength(5));
      // 4 multi-mora words * 3 steps + 1 single-mora word (me) * 2 steps = 14
      expect(session.total, 14);
      expect(session.current, isA<WordDrillStep>());

      final completedIds = <String>[];
      while (!session.finished) {
        session.answer(correct: true);
        final done = session.justCompletedWord;
        if (done != null) completedIds.add(done.id);
        session.next();
      }
      expect(completedIds, hasLength(5));
      expect(completedIds.toSet(),
          equals(session.targetWords.map((w) => w.id).toSet()));
    });

    test(
        'nextStepIsExplore distinguishes intermediate explores from final explore',
        () {
      final session = WordPracticeSession.quickSession(
        <WordEntry>[neko, inu],
        pool: pool,
        knownWordIds: const <String>{},
      );
      // Step 0: explore neko -> next step is explore inu.
      expect(session.current, isA<WordExploreStep>());
      expect(session.nextStepIsExplore, isTrue);

      // Step 1: explore inu -> next step is first drill (not explore).
      session.next();
      expect(session.current, isA<WordExploreStep>());
      expect(session.nextStepIsExplore, isFalse);

      // Step 2: drill -> next step is also a drill.
      session.next();
      expect(session.current, isA<WordDrillStep>());
      expect(session.nextStepIsExplore, isFalse);
    });
  });
}
