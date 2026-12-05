import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import 'support/content.dart';

const _locales = <String>['pt-BR', 'en', 'es'];

void main() {
  final content = loadTestContent();
  final all = <GrammarLesson>[...content.lessons, ...content.writingLessons];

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
    final punctuation = RegExp(r'[\s。、？！]');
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
}
