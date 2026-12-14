import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/widgets/saved_word_button.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/word_detail_sheet_harness.dart';

void main() {
  final h = SheetHarness();
  setUp(h.setUp);

  Finder headerSemantics(String label) => find.byWidgetPredicate((w) =>
      w is Semantics &&
      w.properties.header == true &&
      w.properties.label == label);

  group('ruby header', () {
    testWidgets('plain segments show no ruby row', (tester) async {
      await h.open(tester, buildDetail());
      expect(find.text('本'), findsOneWidget);
      expect(find.text(' '), findsNothing);
      expect(headerSemantics('本'), findsOneWidget);
    });

    testWidgets('ruby segments show their kana and pad the plain ones',
        (tester) async {
      await h.open(
        tester,
        buildDetail(
          header: const [
            RubySegment(text: '食', ruby: 'た'),
            RubySegment(text: 'べる'),
          ],
          displayText: '食べる',
        ),
      );
      expect(find.text('食'), findsOneWidget);
      expect(find.text('た'), findsOneWidget);
      expect(find.text('べる'), findsOneWidget);
      expect(find.text(' '), findsOneWidget);
      expect(headerSemantics('食べる'), findsOneWidget);
    });
  });

  group('dictionary form line', () {
    testWidgets('absent without a dictionary form', (tester) async {
      await h.open(tester, buildDetail());
      expect(find.textContaining('Forma de dicionário'), findsNothing);
    });

    testWidgets('plain form', (tester) async {
      await h.open(tester, buildDetail(dictionaryForm: '食べる'));
      expect(find.text('Forma de dicionário: 食べる'), findsOneWidget);
    });

    testWidgets('attached particle variant needs particle and role',
        (tester) async {
      await h.open(
        tester,
        buildDetail(
          dictionaryForm: 'ごぼう',
          attachedParticle: 'は',
          attachedParticleRole: 'tópico',
        ),
      );
      expect(
          find.text('Forma de dicionário: ごぼう + は (tópico)'), findsOneWidget);
    });

    testWidgets('a particle without a role falls back to the plain form',
        (tester) async {
      await h.open(
        tester,
        buildDetail(dictionaryForm: 'ごぼう', attachedParticle: 'は'),
      );
      expect(find.text('Forma de dicionário: ごぼう'), findsOneWidget);
    });
  });

  group('pronunciation line', () {
    testWidgets('bracketed kana and romaji joined', (tester) async {
      await h.c.setReaderRomaji(true);
      await h.open(tester, buildDetail(showBracketedKana: true));
      expect(find.text('[ほん] · ho-n'), findsOneWidget);
    });

    testWidgets('romaji off keeps only the kana', (tester) async {
      await h.c.setReaderRomaji(false);
      await h.open(tester, buildDetail(showBracketedKana: true));
      expect(find.text('[ほん]'), findsOneWidget);
      expect(find.textContaining('ho-n'), findsNothing);
    });

    testWidgets('romaji alone when kana is hidden', (tester) async {
      await h.c.setReaderRomaji(true);
      await h.open(tester, buildDetail());
      expect(find.text('ho-n'), findsOneWidget);
      expect(find.textContaining('['), findsNothing);
    });

    testWidgets('empty romaji is skipped', (tester) async {
      await h.c.setReaderRomaji(true);
      await h.open(
          tester, buildDetail(showBracketedKana: true, moraRomaji: ''));
      expect(find.text('[ほん]'), findsOneWidget);
    });

    testWidgets('absent when nothing would be shown', (tester) async {
      await h.c.setReaderRomaji(false);
      await h.open(tester, buildDetail());
      expect(find.text('ho-n'), findsNothing);
      expect(find.textContaining('['), findsNothing);
    });
  });

  group('meaning and context note', () {
    testWidgets('meaning alone', (tester) async {
      await h.open(tester, buildDetail());
      expect(find.text('livro'), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsNothing);
    });

    testWidgets('meaning carries the attached particle role', (tester) async {
      await h.open(
        tester,
        buildDetail(attachedParticleRole: 'tópico', dictionaryForm: 'x'),
      );
      expect(find.text('livro (tópico)'), findsOneWidget);
    });

    testWidgets('context note card', (tester) async {
      await h.open(tester, buildDetail(contextNote: 'Nota de contexto'));
      expect(find.text('Nota de contexto'), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
    });
  });

  group('action buttons', () {
    testWidgets('audio and save both present', (tester) async {
      await h.open(tester, buildDetail(audioId: 'ja:word:test'));
      expect(find.text('Ouvir'), findsOneWidget);
      expect(find.byType(SavedWordButton), findsOneWidget);
      await tester.tap(find.text('Ouvir'));
      await tester.pump();
      expect(h.audio.words, <String>['ja:word:test']);
    });

    testWidgets('no audio id hides the listen button', (tester) async {
      await h.open(tester, buildDetail());
      expect(find.text('Ouvir'), findsNothing);
      expect(find.byType(SavedWordButton), findsOneWidget);
    });

    testWidgets('a non-saveable token hides the save button', (tester) async {
      await h.open(tester, buildDetail(audioId: 'a'), token: particleToken);
      expect(find.byType(SavedWordButton), findsNothing);
      expect(find.text('Ouvir'), findsOneWidget);
    });

    testWidgets('a null word hides the save button', (tester) async {
      await h.open(tester, buildDetail(audioId: 'a'), word: null);
      expect(find.byType(SavedWordButton), findsNothing);
      expect(find.text('Ouvir'), findsOneWidget);
    });

    testWidgets('close button is shown', (tester) async {
      await h.open(tester, buildDetail());
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    });
  });
}
