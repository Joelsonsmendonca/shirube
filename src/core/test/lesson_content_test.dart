import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import 'support/content.dart';

const _locales = <String>['pt-BR', 'en', 'es'];

void main() {
  final content = loadTestContent();
  final all = <GrammarLesson>[
    ...content.lessons,
    ...content.writingLessons,
    ...content.readings,
  ];

  test('grammar lessons are 3 to 5 screens and 6 to 8 exercises', () {
    expect(content.lessons, hasLength(20));
    for (final lesson in content.lessons) {
      expect(lesson.steps.length, inInclusiveRange(3, 5), reason: lesson.id);
      expect(lesson.exercises.length, inInclusiveRange(6, 8),
          reason: lesson.id);
      expect(lesson.examples, isNotEmpty, reason: lesson.id);
    }
  });

  test('every grammar lesson keeps the 0.3.1 drill as its first exercise', () {
    for (final lesson in content.lessons) {
      expect(lesson.exercises.first.srsItemId, '${lesson.id}:drill_1');
    }
  });

  test('every text is in pt-BR, en and es and every answer is explained', () {
    for (final lesson in all) {
      for (final l in _locales) {
        expect(lesson.titles[l], isNotEmpty, reason: '${lesson.id} $l');
        for (final s in lesson.steps) {
          expect(s.body[l], isNotEmpty, reason: '${lesson.id} $l');
        }
        for (final e in lesson.examples) {
          expect(e.translations[l], isNotEmpty, reason: '${e.sentence} $l');
          for (final t in e.tokens) {
            expect(t.gloss[l], isNotEmpty, reason: '${t.surface} $l');
          }
        }
        for (final e in lesson.exercises) {
          expect(e.prompt[l], isNotEmpty, reason: '${e.srsItemId} $l');
          expect(e.why?[l], isNotEmpty, reason: '${e.srsItemId} $l');
          if (e is MeaningExercise) {
            for (final o in e.options) {
              expect(o[l], isNotEmpty, reason: '${e.srsItemId} $l');
            }
          }
        }
      }
    }
  });

  test('tapping through an example covers the whole sentence with readings',
      () {
    final punctuation = RegExp(r'[\s。、？！「」『』（）]');
    for (final lesson in all) {
      for (final e in lesson.examples) {
        expect(e.tokens.map((t) => t.surface).join(),
            e.sentence.replaceAll(punctuation, ''),
            reason: e.sentence);
        for (final t in e.tokens) {
          expect(t.reading, isNotNull, reason: '${e.sentence} ${t.surface}');
        }
      }
    }
  });

  test('every grammar lesson opens once every kana is known', () {
    final kana = JapaneseKanaCatalog.build();
    final known = kana.items.map((i) => i.symbol).toSet();
    final statuses = GrammarProgress.compute(
      lessons: content.lessons,
      coverage: KanaCoverage(known),
      knownSymbols: known,
      reviews: const <ReviewEvent>[],
    );
    for (final s in statuses) {
      expect(s.missingKana, isEmpty, reason: s.lesson.id);
    }
  });

  group('stage readings', () {
    final stageReadings =
        content.readings.where((r) => r.after != null).toList();

    test('one closes each stage of the path', () {
      expect(stageReadings.map((r) => r.after), StudyStageKind.values);
    });

    test(
        'stage readings are 3 to 5 sentences and every reading has 3 questions',
        () {
      for (final r in stageReadings) {
        expect(r.examples.length, inInclusiveRange(3, 5), reason: r.id);
      }
      for (final r in content.readings) {
        expect(r.exercises, hasLength(3), reason: r.id);
        expect(r.scenes, isNotEmpty, reason: r.id);
        expect(r.summary, isNotNull, reason: r.id);
        expect(r.attribution, isNotNull, reason: r.id);
        for (final l in _locales) {
          expect(r.summary![l], isNotEmpty, reason: '${r.id} summary $l');
          for (final n in r.notes) {
            expect(n.title[l], isNotEmpty, reason: '${r.id} note title $l');
            expect(n.body[l], isNotEmpty, reason: '${r.id} note body $l');
          }
          for (final s in r.scenes) {
            if (s.image != null) {
              expect(s.alt?[l], isNotEmpty, reason: '${r.id} alt $l');
            }
          }
        }
        for (final e in r.exercises) {
          expect(e.srsItemId, startsWith('${r.id}:'));
        }
      }
    });

    // Each text uses only the writing its stage has taught by then: no
    // katakana after hiragana alone, no kanji before the kanji stage, and no
    // っ or ー before the words stage, since their writing lesson may still
    // be ahead.
    test('use only the writing their stage has taught', () {
      final kana = JapaneseKanaCatalog.build();
      final hiragana = <String>{
        for (final i in kana.items)
          if (i.script == 'hiragana') ...i.symbol.split('')
      };
      final katakana = <String>{
        for (final i in kana.items)
          if (i.script == 'katakana') ...i.symbol.split('')
      };
      final kanji = content.kanji.map((k) => k.symbol).toSet();
      final ignored = RegExp(r'[\s。、？！＿]');
      for (final r in stageReadings) {
        final allowed = <String>{
          ...hiragana,
          if (r.after != StudyStageKind.hiragana) ...katakana,
          if (r.after!.index >= StudyStageKind.words.index) ...<String>{
            'っ',
            'ッ',
            'ー'
          },
          if (r.after == StudyStageKind.kanji) ...kanji,
        };
        final texts = <String>[
          for (final e in r.examples) e.sentence,
          for (final e in r.exercises)
            ...switch (e) {
              ChooseExercise(:final sentence, :final options) => <String>[
                  if (sentence != null) sentence,
                  ...options
                ],
              MeaningExercise(:final sentence) => <String>[sentence],
              BuildExercise(:final blocks) => blocks,
            },
        ];
        for (final text in texts) {
          for (final ch in text.replaceAll(ignored, '').split('')) {
            expect(allowed, contains(ch), reason: '${r.id}: $text');
          }
        }
      }
    });
  });
}
