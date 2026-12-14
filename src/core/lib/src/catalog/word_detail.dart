import 'package:meta/meta.dart';

import 'models.dart';
import 'ruby_text.dart';
import 'study_content.dart';

/// One contextual example sentence displayed inside the word detail sheet.
@immutable
class WordUsageExample {
  const WordUsageExample({
    required this.sentence,
    required this.kanaReading,
    required this.romajiReading,
    required this.translation,
    required this.audio,
  });

  final String sentence;
  final String kanaReading;
  final String romajiReading;
  final String translation;
  final String audio;
}

/// Complete, presentation-ready dictionary card resolved purely in `shirube_core`.
@immutable
class WordDetailEntry {
  WordDetailEntry({
    required List<RubySegment> headerSegments,
    required this.displayText,
    required this.spokenKana,
    required this.moraRomaji,
    required this.showBracketedKana,
    required this.meaning,
    this.dictionaryForm,
    this.attachedParticle,
    this.attachedParticleRole,
    this.audioId,
    this.contextNote,
    List<KanjiDictionaryEntry> kanji = const <KanjiDictionaryEntry>[],
    List<WordUsageExample> examples = const <WordUsageExample>[],
  })  : headerSegments = List<RubySegment>.unmodifiable(headerSegments),
        kanji = List<KanjiDictionaryEntry>.unmodifiable(kanji),
        examples = List<WordUsageExample>.unmodifiable(examples);

  final List<RubySegment> headerSegments;
  final String displayText;
  final String? dictionaryForm;
  final String? attachedParticle;
  final String? attachedParticleRole;
  final String spokenKana;
  final String moraRomaji;
  final bool showBracketedKana;
  final String meaning;
  final String? audioId;
  final String? contextNote;
  final List<KanjiDictionaryEntry> kanji;
  final List<WordUsageExample> examples;
}

/// Pure Dart resolver building the enriched word sheet from offline catalog data.
class WordDetailResolver {
  static const int maxExamples = 3;

  static WordDetailEntry resolve({
    required StudyContent content,
    required GrammarToken token,
    required String locale,
    GrammarExample? contextLine,
    bool attachFollowingParticle = true,
  }) {
    final vocab =
        token.wordId == null ? null : content.readingVocab[token.wordId!];
    final attached = attachFollowingParticle
        ? _followingParticle(content, token, contextLine)
        : null;

    final headerSegments = <RubySegment>[
      ...token.effectiveSegments,
      if (attached != null) RubySegment(text: attached.surface),
    ];
    final displayText = headerSegments.map((s) => s.text).join();

    final baseForm = vocab?.surface ?? token.surface;
    final dictionaryForm =
        (attached != null || baseForm != token.surface) ? baseForm : null;
    final attachedRole = attached == null
        ? null
        : content.readingDictionary.particleRoleFor(attached.surface, locale);

    final baseKana = token.kana ?? vocab?.kana ?? token.surface;
    final particleKana = attached?.kana ?? attached?.surface ?? '';
    final spokenKana = '$baseKana$particleKana';
    final moraRomaji = _moraRomajiFor(spokenKana, fallback: token.reading);

    final meaning = vocab?.translationFor(locale) ?? token.glossFor(locale);
    final audioId = content.readingDictionary.clipFor(
          token.surface,
          particle: attached?.surface,
        ) ??
        vocab?.audio ??
        vocab?.id ??
        token.wordId;

    final kanji = _resolveKanji(content, token, vocab);
    final examples = _resolveExamples(
      content: content,
      token: token,
      contextLine: contextLine,
      locale: locale,
    );

    return WordDetailEntry(
      headerSegments: headerSegments,
      displayText: displayText,
      dictionaryForm: dictionaryForm,
      attachedParticle: attached?.surface,
      attachedParticleRole: attachedRole,
      spokenKana: spokenKana,
      moraRomaji: moraRomaji,
      showBracketedKana: spokenKana != displayText,
      meaning: meaning,
      audioId: audioId,
      contextNote: vocab?.descriptionFor(locale),
      kanji: kanji,
      examples: examples,
    );
  }

  /// Formats a sentence into natural word+particle phonetic chunks for kana
  /// (`[おばあさんわ かわで ...]`) and mora romaji (`o-ba-a-sa-n-wa ka-wa-de ...`).
  static (String kana, String romaji) formatSentenceReading(
    List<GrammarToken> tokens,
  ) {
    final kanaGroups = <String>[];
    final romajiGroups = <String>[];

    for (var i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      var kana = _stripNonKana(token.kana ?? token.surface);
      if (kana.isEmpty) continue;

      final shouldAttach = i + 1 < tokens.length &&
          !token.isParticle &&
          token.trailingPunctuation.isEmpty &&
          tokens[i + 1].isParticle &&
          tokens[i + 1].leadingPunctuation.isEmpty &&
          !_standaloneEndParticles.contains(tokens[i + 1].surface);

      if (shouldAttach) {
        final next = tokens[++i];
        kana += _stripNonKana(next.kana ?? next.surface);
      }

      kanaGroups.add(kana);
      romajiGroups.add(_moraRomajiFor(kana));
    }

    return (kanaGroups.join(' '), romajiGroups.join(' '));
  }

  static const Set<String> _standaloneEndParticles = <String>{
    'です',
    'でした',
    'ね',
    'か',
  };

  static final RegExp _nonKana = RegExp(r'[^\u3041-\u3096\u30A1-\u30FA\u30FC]');

  static String _stripNonKana(String value) => value.replaceAll(_nonKana, '');

  static String _moraRomajiFor(String kana, {String? fallback}) {
    final clean = _stripNonKana(kana);
    if (clean.isEmpty) return fallback ?? kana;
    return RubyText.moraHint(clean, romaji: true);
  }

  static GrammarToken? _followingParticle(
    StudyContent content,
    GrammarToken token,
    GrammarExample? line,
  ) {
    if (line == null ||
        token.isParticle ||
        token.trailingPunctuation.isNotEmpty) {
      return null;
    }
    final index = line.tokens.indexWhere((t) => identical(t, token));
    final resolvedIndex = index >= 0 ? index : line.tokens.indexOf(token);
    if (resolvedIndex < 0 || resolvedIndex + 1 >= line.tokens.length) {
      return null;
    }
    final next = line.tokens[resolvedIndex + 1];
    if (!next.isParticle || next.leadingPunctuation.isNotEmpty) return null;
    if (!content.readingDictionary.particleRoles.containsKey(next.surface)) {
      return null;
    }
    return next;
  }

  static List<KanjiDictionaryEntry> _resolveKanji(
    StudyContent content,
    GrammarToken token,
    StoryVocabEntry? vocab,
  ) {
    final seen = <String>{};
    final out = <KanjiDictionaryEntry>[];
    final sources = <String>[
      token.surface,
      if (vocab != null && vocab.surface != token.surface) vocab.surface,
    ];

    for (final text in sources) {
      for (final rune in text.runes) {
        if (!RubyText.isKanjiRune(rune)) continue;
        final ch = String.fromCharCode(rune);
        if (!seen.add(ch)) continue;
        final fromDict = content.readingDictionary.kanjiBySymbol[ch];
        if (fromDict != null) {
          out.add(fromDict);
          continue;
        }
        final fromCatalog = content.kanji
            .where((item) => item.script == 'kanji' && item.symbol == ch)
            .firstOrNull;
        if (fromCatalog != null) {
          out.add(KanjiDictionaryEntry(
            symbol: fromCatalog.symbol,
            meanings: fromCatalog.meanings,
            radical: fromCatalog.symbol,
            radicalMeaning: fromCatalog.meanings,
            onReadings: fromCatalog.onReadings,
            kunReadings: fromCatalog.kunReadings,
          ));
        }
      }
    }
    return out;
  }

  static List<WordUsageExample> _resolveExamples({
    required StudyContent content,
    required GrammarToken token,
    required GrammarExample? contextLine,
    required String locale,
  }) {
    final seenSentences = <String>{};
    final out = <WordUsageExample>[];

    void addLine(GrammarExample line) {
      if (out.length >= maxExamples) return;
      if (!seenSentences.add(line.sentence)) return;
      final (kana, romaji) = formatSentenceReading(line.tokens);
      out.add(WordUsageExample(
        sentence: line.sentence,
        kanaReading: kana,
        romajiReading: romaji,
        translation: line.translationFor(locale),
        audio: line.audio,
      ));
    }

    if (contextLine != null) {
      addLine(contextLine);
    }

    bool matches(GrammarExample line) => line.tokens.any((t) =>
        (token.wordId != null && t.wordId == token.wordId) ||
        (token.wordId == null && t.surface == token.surface));

    for (final story in content.readings) {
      for (final line in story.examples) {
        if (out.length >= maxExamples) return out;
        if (matches(line)) addLine(line);
      }
    }

    for (final line in content.readingDictionary.examples) {
      if (out.length >= maxExamples) return out;
      if (matches(line)) addLine(line);
    }

    return out;
  }
}
