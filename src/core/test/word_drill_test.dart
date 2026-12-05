import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

WordEntry _w(String slug, String text, String meaning) => WordEntry(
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
    );

void main() {
  final kyou = _w('kyou', 'きょう', 'today');
  final pool = <WordEntry>[
    kyou,
    _w('inu', 'いぬ', 'dog'),
    _w('neko', 'ねこ', 'cat'),
    _w('me', 'め', 'eye'),
    _w('kyou2', 'きょう', 'today'),
  ];

  test('splits a word into the kana a learner taps', () {
    expect(WordDrill.morae('きょう'), <String>['きょ', 'う']);
    expect(WordDrill.morae('きって'), <String>['き', 'っ', 'て']);
    expect(WordDrill.morae('コーヒー'), <String>['コ', 'ー', 'ヒ', 'ー']);
  });

  test('cycles listen, read and build, all on the word card', () {
    final kinds = <WordDrillKind>[
      for (var v = 0; v < 3; v++)
        WordDrill.forWord(kyou, variant: v, pool: pool).kind,
    ];
    expect(kinds, <WordDrillKind>[
      WordDrillKind.listen,
      WordDrillKind.read,
      WordDrillKind.build,
    ]);
    for (var v = 0; v < 3; v++) {
      expect(WordDrill.forWord(kyou, variant: v, pool: pool).exercise.srsItemId,
          kyou.id);
    }
  });

  test('meaning options are distinct and include the word', () {
    final e = WordDrill.forWord(kyou, variant: 1, pool: pool).exercise
        as MeaningExercise;
    expect(e.sentence, 'きょう');
    expect(e.options, hasLength(3));
    final meanings = e.options.map((o) => o['en']).toList();
    expect(meanings.toSet(), hasLength(3));
    expect(e.optionFor(e.answer, 'en'), 'today');
  });

  test('build uses the word in kana plus one decoy from another word', () {
    final e = WordDrill.forWord(kyou, variant: 2, pool: pool).exercise
        as BuildExercise;
    expect(e.blocks, <String>['きょ', 'う']);
    expect(e.extra, hasLength(1));
    expect(e.blocks, isNot(contains(e.extra.single)));
  });

  test('a one-kana word is read instead of built', () {
    final drill = WordDrill.forWord(pool[3], variant: 2, pool: pool);
    expect(drill.kind, WordDrillKind.read);
  });

  test('the same word and variant always give the same drill', () {
    final a = WordDrill.forWord(kyou, variant: 1, pool: pool).exercise
        as MeaningExercise;
    final b = WordDrill.forWord(kyou, variant: 1, pool: pool).exercise
        as MeaningExercise;
    expect(a.options, b.options);
    expect(a.answer, b.answer);
  });
}
