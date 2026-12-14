import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/word_detail_sheet_harness.dart';

void main() {
  final h = SheetHarness();
  setUp(h.setUp);

  group('kanji section', () {
    testWidgets('absent without kanji', (tester) async {
      await h.open(tester, buildDetail());
      expect(find.text('Kanji desta palavra'), findsNothing);
    });

    testWidgets('card without parts shows radical and no readings',
        (tester) async {
      await h.open(tester, buildDetail(kanji: [buildKanji()]));
      expect(find.text('Kanji desta palavra'), findsOneWidget);
      expect(find.text('食'), findsOneWidget);
      expect(find.text('comer'), findsOneWidget);
      expect(find.text('Radical: 食 (comida)'), findsOneWidget);
      expect(find.textContaining('On:'), findsNothing);
      expect(find.textContaining('Kun:'), findsNothing);
    });

    testWidgets('card with parts lists them', (tester) async {
      await h.open(
          tester,
          buildDetail(kanji: [
            buildKanji(parts: ['人', '良'])
          ]));
      expect(find.text('Radical: 食 (comida) · Partes: 人 良'), findsOneWidget);
    });

    testWidgets('on and kun readings joined, kun formatted', (tester) async {
      await h.open(
        tester,
        buildDetail(
          kanji: [
            buildKanji(on: ['ショク', 'ジキ'], kun: ['た.べる', 'く.う'])
          ],
        ),
      );
      expect(find.text('On: ショク、ジキ · Kun: た(べる)、く(う)'), findsOneWidget);
    });

    testWidgets('only on readings', (tester) async {
      await h.open(
          tester,
          buildDetail(kanji: [
            buildKanji(on: ['ショク'])
          ]));
      expect(find.text('On: ショク'), findsOneWidget);
    });

    testWidgets('only kun readings', (tester) async {
      await h.open(
          tester,
          buildDetail(kanji: [
            buildKanji(kun: ['た.べる'])
          ]));
      expect(find.text('Kun: た(べる)'), findsOneWidget);
    });

    testWidgets('renders one card per kanji', (tester) async {
      await h.open(tester, buildDetail(kanji: [buildKanji(), buildKanji()]));
      expect(find.text('comer'), findsNWidgets(2));
    });
  });

  group('examples section', () {
    testWidgets('absent without examples', (tester) async {
      await h.open(tester, buildDetail());
      expect(find.text('Exemplos de uso'), findsNothing);
      expect(find.text('Ouvir a frase'), findsNothing);
    });

    testWidgets('sentence, translation, readings and audio', (tester) async {
      await h.c.setReaderRomaji(true);
      await h.open(tester, buildDetail(examples: [usageExample]));
      expect(find.text('Exemplos de uso'), findsOneWidget);
      expect(find.text('ほんをよむ'), findsOneWidget);
      expect(find.text('Eu leio um livro.'), findsOneWidget);
      expect(find.text('[ほんをよむ] · hon o yomu'), findsOneWidget);
      await tester.tap(find.text('Ouvir a frase'));
      await tester.pump();
      expect(h.audio.sentences, <String>['example_audio_1']);
    });

    testWidgets('romaji off keeps only the kana reading', (tester) async {
      await h.c.setReaderRomaji(false);
      await h.open(tester, buildDetail(examples: [usageExample]));
      expect(find.text('[ほんをよむ]'), findsOneWidget);
      expect(find.textContaining('hon o yomu'), findsNothing);
    });

    testWidgets('empty kana keeps only the romaji', (tester) async {
      await h.c.setReaderRomaji(true);
      await h.open(
        tester,
        buildDetail(examples: [
          const WordUsageExample(
            sentence: 'ほんをよむ',
            kanaReading: '',
            romajiReading: 'hon o yomu',
            translation: 'Eu leio um livro.',
            audio: 'a',
          ),
        ]),
      );
      expect(find.text('hon o yomu'), findsOneWidget);
    });

    testWidgets('no reading line when both parts are empty', (tester) async {
      await h.c.setReaderRomaji(false);
      await h.open(
        tester,
        buildDetail(examples: [
          const WordUsageExample(
            sentence: 'ほんをよむ',
            kanaReading: '',
            romajiReading: 'hon o yomu',
            translation: 'Eu leio um livro.',
            audio: 'a',
          ),
        ]),
      );
      expect(find.text('hon o yomu'), findsNothing);
      expect(find.textContaining('['), findsNothing);
    });
  });
}
