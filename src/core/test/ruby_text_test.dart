import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

void main() {
  group('RubyText.parse', () {
    test('parses plain kana without ruby', () {
      final parsed = RubyText.parse('いぬ');
      expect(parsed.plain, 'いぬ');
      expect(parsed.kana, 'いぬ');
      expect(parsed.segments, const <RubySegment>[RubySegment(text: 'いぬ')]);
      expect(parsed.hasRuby, isFalse);
    });

    test('parses kanji with okurigana keeping ruby strictly over kanji', () {
      final parsed = RubyText.parse('{食:た}べます');
      expect(parsed.plain, '食べます');
      expect(parsed.kana, 'たべます');
      expect(parsed.hasRuby, isTrue);
      expect(parsed.segments, const <RubySegment>[
        RubySegment(text: '食', ruby: 'た'),
        RubySegment(text: 'べます'),
      ]);
    });

    test('parses jukujikun group ruby and multi-kanji compounds', () {
      final parsed = RubyText.parse('{桃:もも}{太:た}{郎:ろう}');
      expect(parsed.plain, '桃太郎');
      expect(parsed.kana, 'ももたろう');
      expect(parsed.segments, hasLength(3));

      final group = RubyText.parse('{今日:きょう}');
      expect(group.plain, '今日');
      expect(group.kana, 'きょう');
      expect(group.segments, const <RubySegment>[
        RubySegment(text: '今日', ruby: 'きょう'),
      ]);
    });

    test('rejects unannotated kanji when strict', () {
      expect(
        () => RubyText.parse('天気'),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'CATALOG_INVALID_FIELD')),
      );
    });

    test('rejects malformed braces, empty base, or non-kana ruby', () {
      for (final bad in <String>[
        '{食:た',
        '食:た}',
        '{:た}',
        '{食:}',
        '{食:ta}',
        '{{食:た}:た}',
        '{食:た:べ}',
      ]) {
        expect(
          () => RubyText.parse(bad),
          throwsA(isA<DomainError>()
              .having((e) => e.code, 'code', 'CATALOG_INVALID_FIELD')),
          reason: bad,
        );
      }
    });
  });

  group('RubyText.shouldShowRuby', () {
    const seg = RubySegment(text: '天気', ruby: 'てんき');

    test('mode all always shows ruby; mode none never shows ruby', () {
      expect(
        RubyText.shouldShowRuby(
            seg, FuriganaMode.all, const <String>{'天', '気'}),
        isTrue,
      );
      expect(
        RubyText.shouldShowRuby(seg, FuriganaMode.none, const <String>{}),
        isFalse,
      );
    });

    test(
        'mode unknownKanji hides ruby only when every kanji in the group is known',
        () {
      expect(
        RubyText.shouldShowRuby(
            seg, FuriganaMode.unknownKanji, const <String>{'天'}),
        isTrue,
      );
      expect(
        RubyText.shouldShowRuby(
            seg, FuriganaMode.unknownKanji, const <String>{'天', '気'}),
        isFalse,
      );
      expect(
        RubyText.shouldShowRuby(const RubySegment(text: 'ます'),
            FuriganaMode.unknownKanji, const <String>{}),
        isFalse,
      );
    });
  });

  group('RubyText.splitMoras and moraHint', () {
    test('splits sokuon, long vowels, n, and yoon cleanly into moras', () {
      expect(RubyText.splitMoras('きって'), <String>['き', 'っ', 'て']);
      expect(RubyText.splitMoras('おばあさん'), <String>['お', 'ば', 'あ', 'さ', 'ん']);
      expect(RubyText.splitMoras('きょう'), <String>['きょ', 'う']);
      expect(RubyText.splitMoras('コーヒー'), <String>['コ', 'ー', 'ヒ', 'ー']);
      expect(RubyText.splitMoras('がっこう'), <String>['が', 'っ', 'こ', 'う']);
    });

    test('formats kana mora hint and romaji mora hint', () {
      expect(RubyText.moraHint('きって', romaji: false), 'き・っ・て');
      expect(RubyText.moraHint('きって', romaji: true), 'ki-t-te');
      expect(RubyText.moraHint('おばあさん', romaji: true), 'o-ba-a-sa-n');
      expect(RubyText.moraHint('きょう', romaji: true), 'kyo-u');
      expect(RubyText.moraHint('いしゃ', romaji: true), 'i-sha');
      expect(RubyText.moraHint('コーヒー', romaji: true), 'ko-o-hi-i');
    });

    test('handles particle wa/o/e overrides in sentence mora breakdown', () {
      expect(
        RubyText.sentenceMoraHint(
          const <GrammarToken>[
            GrammarToken(
              surface: 'わたし',
              kana: 'わたし',
              reading: 'watashi',
              gloss: <String, String>{'en': 'I'},
            ),
            GrammarToken(
              surface: 'は',
              kana: 'わ',
              reading: 'wa',
              gloss: <String, String>{'en': 'topic'},
              isParticle: true,
            ),
          ],
          romaji: false,
        ),
        'わ・た・し  わ',
      );
      expect(
        RubyText.sentenceMoraHint(
          const <GrammarToken>[
            GrammarToken(
              surface: 'わたし',
              kana: 'わたし',
              reading: 'watashi',
              gloss: <String, String>{'en': 'I'},
            ),
            GrammarToken(
              surface: 'は',
              kana: 'わ',
              reading: 'wa',
              gloss: <String, String>{'en': 'topic'},
              isParticle: true,
            ),
          ],
          romaji: true,
        ),
        'wa-ta-shi  wa',
      );
    });
  });
}
