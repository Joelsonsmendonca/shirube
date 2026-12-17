import 'package:meta/meta.dart';

import '../i18n/locale_registry.dart';
import 'ruby_text.dart';
import 'study_path.dart';

/// Language- and script-agnostic study item (character, syllable, or kanji).
@immutable
class StudyItem {
  StudyItem({
    required this.id,
    required this.language,
    required this.script,
    required this.category,
    required this.symbol,
    required this.reading,
    required this.groupId,
    required Map<String, String> mnemonics,
    this.kanjiVgFile,
    this.kanjiVgSmallFile,
    Map<String, String> meanings = const <String, String>{},
    List<String> onReadings = const <String>[],
    List<String> kunReadings = const <String>[],
    this.example,
  })  : mnemonics = Map<String, String>.unmodifiable(mnemonics),
        meanings = Map<String, String>.unmodifiable(meanings),
        onReadings = List<String>.unmodifiable(onReadings),
        kunReadings = List<String>.unmodifiable(kunReadings);

  final String id;
  final String language;
  final String script;
  final String category;
  final String symbol;
  final String reading;
  final String groupId;
  final Map<String, String> mnemonics;
  final String? kanjiVgFile;

  /// For a yoon: the small ゃ, ゅ or ょ drawn to the right of [kanjiVgFile].
  final String? kanjiVgSmallFile;

  /// Kanji only; a kana is its own sound and carries no meaning.
  final Map<String, String> meanings;
  final List<String> onReadings;

  /// KANJIDIC notation: the okurigana follows a dot, as in おお.きい.
  final List<String> kunReadings;
  final KanjiExample? example;

  String? meaningFor(String locale, {String fallbackLocale = 'en'}) =>
      meanings.isEmpty
          ? null
          : LocaleRegistry.resolveLocalizedMap(meanings, locale,
              fallbackLocale: fallbackLocale);

  static String displayKun(String kun) {
    final dot = kun.indexOf('.');
    return dot < 0
        ? kun
        : '${kun.substring(0, dot)}(${kun.substring(dot + 1)})';
  }

  String mnemonicFor(String locale, {String fallbackLocale = 'en'}) =>
      LocaleRegistry.resolveLocalizedMap(
        mnemonics,
        locale,
        fallbackLocale: fallbackLocale,
      );
}

/// A common word using the kanji, also spelled in kana so a learner who
/// knows the kana can read it.
@immutable
class KanjiExample {
  KanjiExample({
    required this.written,
    required this.kana,
    required Map<String, String> meanings,
  }) : meanings = Map<String, String>.unmodifiable(meanings);

  final String written;
  final String kana;
  final Map<String, String> meanings;

  String meaningFor(String locale, {String fallbackLocale = 'en'}) =>
      LocaleRegistry.resolveLocalizedMap(meanings, locale,
          fallbackLocale: fallbackLocale);
}

@immutable
class StudyBatch {
  StudyBatch({
    required this.id,
    required this.language,
    required this.script,
    required this.category,
    required this.order,
    required List<String> itemIds,
    required Map<String, String> titles,
  })  : itemIds = List<String>.unmodifiable(itemIds),
        titles = Map<String, String>.unmodifiable(titles);

  final String id;
  final String language;
  final String script;
  final String category;
  final int order;
  final List<String> itemIds;
  final Map<String, String> titles;

  String titleFor(String locale, {String fallbackLocale = 'en'}) =>
      LocaleRegistry.resolveLocalizedMap(
        titles,
        locale,
        fallbackLocale: fallbackLocale,
      );
}

@immutable
class ConfusableGroup {
  ConfusableGroup({
    required this.id,
    required this.language,
    required this.script,
    required List<String> symbols,
    required Map<String, String> tip,
  })  : symbols = List<String>.unmodifiable(symbols),
        tip = Map<String, String>.unmodifiable(tip);

  final String id;
  final String language;
  final String script;
  final List<String> symbols;
  final Map<String, String> tip;

  String tipFor(String locale, {String fallbackLocale = 'en'}) =>
      LocaleRegistry.resolveLocalizedMap(tip, locale,
          fallbackLocale: fallbackLocale);
}

@immutable
class BatchProgress {
  BatchProgress({
    required Set<String> unlockedBatchIds,
    Set<String> completedBatchIds = const <String>{},
  })  : unlockedBatchIds = Set<String>.unmodifiable(unlockedBatchIds),
        completedBatchIds = Set<String>.unmodifiable(completedBatchIds);

  final Set<String> unlockedBatchIds;
  final Set<String> completedBatchIds;

  bool isUnlocked(String batchId) => unlockedBatchIds.contains(batchId);
  bool isCompleted(String batchId) => completedBatchIds.contains(batchId);

  BatchProgress unlock(String batchId) => BatchProgress(
        unlockedBatchIds: <String>{...unlockedBatchIds, batchId},
        completedBatchIds: completedBatchIds,
      );

  BatchProgress complete(String batchId) => BatchProgress(
        unlockedBatchIds: <String>{...unlockedBatchIds, batchId},
        completedBatchIds: <String>{...completedBatchIds, batchId},
      );
}

@immutable
class StudyCatalog {
  StudyCatalog({
    required List<StudyItem> items,
    required List<StudyBatch> batches,
    required List<ConfusableGroup> confusablePairs,
  })  : items = List<StudyItem>.unmodifiable(items),
        batches = List<StudyBatch>.unmodifiable(batches),
        confusablePairs = List<ConfusableGroup>.unmodifiable(confusablePairs);

  final List<StudyItem> items;
  final List<StudyBatch> batches;
  final List<ConfusableGroup> confusablePairs;
}

@immutable
class WordEntry {
  const WordEntry({
    required this.id,
    required this.language,
    required this.script,
    required this.text,
    required this.reading,
    required this.translations,
    this.kana,
    this.example,
    this.politeForm,
  });

  final String id;
  final String language;
  final String script;
  final String text;
  final String reading;
  final Map<String, String> translations;
  final String? kana;
  final WordExample? example;

  /// Only verbs: the ます form that the example sentence uses.
  final String? politeForm;

  String translationFor(String locale, {String fallbackLocale = 'en'}) =>
      LocaleRegistry.resolveLocalizedMap(
        translations,
        locale,
        fallbackLocale: fallbackLocale,
      );
}

/// A short sentence that uses the word, read aloud offline.
@immutable
class WordExample {
  const WordExample({
    required this.sentence,
    required this.reading,
    required this.translations,
    required this.audio,
  });

  final String sentence;
  final String reading;
  final Map<String, String> translations;
  final String audio;

  String translationFor(String locale, {String fallbackLocale = 'en'}) =>
      _localized(translations, locale, fallbackLocale);
}

String _localized(Map<String, String> map, String locale, String fallback) =>
    LocaleRegistry.resolveLocalizedMap(map, locale, fallbackLocale: fallback);

@immutable
class GrammarToken {
  const GrammarToken({
    required this.surface,
    required this.gloss,
    this.reading,
    this.kana,
    this.ruby = const <RubySegment>[],
    this.wordId,
    this.isParticle = false,
    this.isProperNoun = false,
    this.leadingPunctuation = '',
    this.trailingPunctuation = '',
  });

  final String surface;

  /// Romaji, so a beginner can sound out a word before knowing its kana.
  final String? reading;

  /// Kana reading (hiragana/katakana), e.g. `たべます` or `わ` for topic `は`.
  final String? kana;

  /// Inline ruby segments when the surface contains kanji.
  final List<RubySegment> ruby;

  final Map<String, String> gloss;

  /// Canonical vocabulary ID (`ja:word:<slug>`) when this token can be saved
  /// into the learner's spaced-repetition queue.
  final String? wordId;
  final bool isParticle;
  final bool isProperNoun;
  final String leadingPunctuation;
  final String trailingPunctuation;

  bool get isSaveable => wordId != null && !isParticle && !isProperNoun;

  List<RubySegment> get effectiveSegments =>
      ruby.isNotEmpty ? ruby : <RubySegment>[RubySegment(text: surface)];

  String glossFor(String locale, {String fallbackLocale = 'en'}) =>
      _localized(gloss, locale, fallbackLocale);
}

enum StoryVocabKind { word, particle, properNoun }

/// Shared vocabulary entry referenced by reading stories. Words reuse the
/// canonical catalog ID when they also live in `words/*.json`.
@immutable
class StoryVocabEntry {
  const StoryVocabEntry({
    required this.id,
    required this.kind,
    required this.surface,
    required this.kana,
    required this.romaji,
    required this.translations,
    this.audio,
    this.descriptions,
    this.forms = const <String>[],
    this.example,
  });

  final String id;
  final StoryVocabKind kind;
  final String surface;
  final String kana;
  final String romaji;
  final Map<String, String> translations;

  /// Names `assets/audio/word_<audio>.mp3` when present.
  final String? audio;

  /// Optional localized context for unfamiliar cultural or food terms.
  final Map<String, String>? descriptions;

  /// Inflected or alternate surface spellings in stories that map back to
  /// this study form (e.g. `行きました` -> `行きます`).
  final List<String> forms;

  final WordExample? example;

  bool get isSaveable => kind == StoryVocabKind.word;

  String translationFor(String locale, {String fallbackLocale = 'en'}) =>
      _localized(translations, locale, fallbackLocale);

  String? descriptionFor(String locale, {String fallbackLocale = 'en'}) =>
      descriptions == null
          ? null
          : _localized(descriptions!, locale, fallbackLocale);

  WordEntry toWordEntry({WordExample? contextExample}) => WordEntry(
        id: id,
        language: 'ja',
        script: RubyText.containsKanji(surface) ? 'kanji' : 'hiragana',
        text: surface,
        reading: romaji,
        kana: kana,
        translations: translations,
        example: contextExample ?? example,
      );
}

@immutable
class StoryScene {
  const StoryScene({
    required this.lines,
    this.image,
    this.alt,
  });

  /// Asset path like `assets/images/stories/momotaro_1.webp`, or null.
  final String? image;
  final Map<String, String>? alt;
  final List<GrammarExample> lines;

  String? altFor(String locale, {String fallbackLocale = 'en'}) =>
      alt == null ? null : _localized(alt!, locale, fallbackLocale);
}

@immutable
class CulturalNote {
  const CulturalNote({
    required this.title,
    required this.body,
    required this.sourceUrl,
    required this.sourceLabel,
    required this.accessedOn,
  });

  final Map<String, String> title;
  final Map<String, String> body;
  final String sourceUrl;
  final String sourceLabel;
  final String accessedOn;

  String titleFor(String locale, {String fallbackLocale = 'en'}) =>
      _localized(title, locale, fallbackLocale);

  String bodyFor(String locale, {String fallbackLocale = 'en'}) =>
      _localized(body, locale, fallbackLocale);
}

@immutable
class StoryAttribution {
  const StoryAttribution({
    required this.source,
    required this.license,
    this.sourceUrl,
  });

  final String source;
  final String? sourceUrl;
  final String license;
}

@immutable
class GrammarExample {
  const GrammarExample({
    required this.sentence,
    required this.tokens,
    required this.translations,
    required this.audio,
  });

  final String sentence;
  final List<GrammarToken> tokens;
  final Map<String, String> translations;

  /// Names assets/audio/sentence_<audio>.mp3.
  final String audio;

  WordExample asWordExample() => WordExample(
        sentence: sentence,
        reading: tokens.map((t) => t.reading ?? t.surface).join(' '),
        translations: translations,
        audio: audio,
      );

  String translationFor(String locale, {String fallbackLocale = 'en'}) =>
      _localized(translations, locale, fallbackLocale);
}

@immutable
class LessonStep {
  const LessonStep({required this.body, this.pattern});

  final Map<String, String> body;

  /// The sentence shape the screen teaches, such as `A は B です`.
  final String? pattern;

  String bodyFor(String locale, {String fallbackLocale = 'en'}) =>
      _localized(body, locale, fallbackLocale);
}

@immutable
sealed class LessonExercise {
  const LessonExercise({
    required this.srsItemId,
    required this.prompt,
    this.why,
  });

  final String srsItemId;
  final Map<String, String> prompt;

  /// Shown with the right answer after a mistake.
  final Map<String, String>? why;

  String? whyFor(String locale, {String fallbackLocale = 'en'}) =>
      why == null ? null : _localized(why!, locale, fallbackLocale);

  String promptFor(String locale, {String fallbackLocale = 'en'}) =>
      _localized(prompt, locale, fallbackLocale);
}

/// Pick the right Japanese option: a particle for a gap, the changed form of
/// a sentence, or the sentence heard when only [audio] is played.
@immutable
class ChooseExercise extends LessonExercise {
  const ChooseExercise({
    required super.srsItemId,
    required super.prompt,
    required this.options,
    required this.answer,
    super.why,
    this.sentence,
    this.audio,
  });

  final String? sentence;
  final String? audio;
  final List<String> options;
  final String answer;

  bool isCorrect(String option) => option == answer;
}

/// Read or hear a Japanese sentence and pick what it means.
@immutable
class MeaningExercise extends LessonExercise {
  const MeaningExercise({
    required super.srsItemId,
    required super.prompt,
    required this.sentence,
    required this.options,
    required this.answer,
    super.why,
    this.audio,
  });

  final String sentence;
  final String? audio;
  final List<Map<String, String>> options;
  final int answer;

  bool isCorrect(int option) => option == answer;

  String optionFor(int index, String locale, {String fallbackLocale = 'en'}) =>
      _localized(options[index], locale, fallbackLocale);
}

/// Put the blocks of a sentence in order; [extra] blocks are decoys.
@immutable
class BuildExercise extends LessonExercise {
  const BuildExercise({
    required super.srsItemId,
    required super.prompt,
    required this.blocks,
    required this.extra,
    super.why,
  });

  final List<String> blocks;
  final List<String> extra;

  List<String> get tiles => <String>[...blocks, ...extra];

  bool isCorrect(List<String> answer) =>
      answer.length == blocks.length &&
      <int>[for (var i = 0; i < blocks.length; i++) i]
          .every((i) => answer[i] == blocks[i]);
}

enum LessonKind { grammar, writing, reading }

@immutable
class GrammarLesson {
  const GrammarLesson({
    required this.id,
    required this.language,
    required this.kind,
    required this.level,
    required this.order,
    required this.titles,
    required this.steps,
    required this.examples,
    required this.exercises,
    this.before,
    this.teaches = const <String>[],
    this.after,
    this.readingLevel,
    this.minutes,
    this.summary,
    this.readingAge,
    this.nativeTitle,
    this.guide = const {},
    this.beforeReading = const <String>[],
    this.scenes = const <StoryScene>[],
    this.notes = const <CulturalNote>[],
    this.attribution,
  });

  final String id;
  final String language;
  final LessonKind kind;
  final String level;
  final int order;
  final Map<String, String> titles;
  final List<LessonStep> steps;
  final List<GrammarExample> examples;
  final List<LessonExercise> exercises;

  /// For a writing lesson: the batch or lesson it is studied right before.
  final String? before;

  /// For a writing lesson: signs, such as っ, that words may only use once
  /// this lesson is finished.
  final List<String> teaches;

  /// For a stage-closing reading: the stage of the path it suggests after.
  /// Library-only stories leave this null.
  final StudyStageKind? after;

  /// Library section (1 = First readings, 2 = Folktales, ...).
  final int? readingLevel;
  final int? minutes;
  final Map<String, String>? summary;
  final String? nativeTitle;
  final Map<String, String>? readingAge;
  final Map<String, Map<String, String>> guide;
  String? guideFor(String section, String locale) {
    final entry = guide[section];
    return entry == null ? null : _localized(entry, locale, 'en');
  }

  final List<String> beforeReading;
  final List<StoryScene> scenes;
  final List<CulturalNote> notes;
  final StoryAttribution? attribution;

  String titleFor(String locale, {String fallbackLocale = 'en'}) =>
      _localized(titles, locale, fallbackLocale);

  String? summaryFor(String locale, {String fallbackLocale = 'en'}) =>
      summary == null ? null : _localized(summary!, locale, fallbackLocale);

  String? readingAgeFor(String locale, {String fallbackLocale = 'en'}) =>
      readingAge == null
          ? null
          : _localized(readingAge!, locale, fallbackLocale);
}

/// Offline kanji reference entry for the reading word detail sheet.
@immutable
class KanjiDictionaryEntry {
  KanjiDictionaryEntry({
    required this.symbol,
    required Map<String, String> meanings,
    required this.radical,
    required Map<String, String> radicalMeaning,
    List<String> parts = const <String>[],
    List<String> onReadings = const <String>[],
    List<String> kunReadings = const <String>[],
  })  : meanings = Map<String, String>.unmodifiable(meanings),
        radicalMeaning = Map<String, String>.unmodifiable(radicalMeaning),
        parts = List<String>.unmodifiable(parts),
        onReadings = List<String>.unmodifiable(onReadings),
        kunReadings = List<String>.unmodifiable(kunReadings);

  final String symbol;
  final Map<String, String> meanings;
  final String radical;
  final Map<String, String> radicalMeaning;
  final List<String> parts;
  final List<String> onReadings;
  final List<String> kunReadings;

  String meaningFor(String locale, {String fallbackLocale = 'en'}) =>
      _localized(meanings, locale, fallbackLocale);

  String radicalMeaningFor(String locale, {String fallbackLocale = 'en'}) =>
      _localized(radicalMeaning, locale, fallbackLocale);
}

/// Offline dictionary enrichment for reading words: particle role glosses,
/// exact surface/inflected audio clips, kanji breakdowns, and extra examples.
@immutable
class ReadingDictionary {
  ReadingDictionary({
    Map<String, Map<String, String>> particleRoles =
        const <String, Map<String, String>>{},
    Map<String, String> clips = const <String, String>{},
    Map<String, KanjiDictionaryEntry> kanjiBySymbol =
        const <String, KanjiDictionaryEntry>{},
    List<GrammarExample> examples = const <GrammarExample>[],
  })  : particleRoles = Map<String, Map<String, String>>.unmodifiable(<String,
            Map<String, String>>{
          for (final e in particleRoles.entries)
            e.key: Map<String, String>.unmodifiable(e.value),
        }),
        clips = Map<String, String>.unmodifiable(clips),
        kanjiBySymbol =
            Map<String, KanjiDictionaryEntry>.unmodifiable(kanjiBySymbol),
        examples = List<GrammarExample>.unmodifiable(examples);

  const ReadingDictionary.empty()
      : particleRoles = const <String, Map<String, String>>{},
        clips = const <String, String>{},
        kanjiBySymbol = const <String, KanjiDictionaryEntry>{},
        examples = const <GrammarExample>[];

  final Map<String, Map<String, String>> particleRoles;
  final Map<String, String> clips;
  final Map<String, KanjiDictionaryEntry> kanjiBySymbol;
  final List<GrammarExample> examples;

  String? particleRoleFor(
    String surface,
    String locale, {
    String fallbackLocale = 'en',
  }) {
    final map = particleRoles[surface];
    return map == null ? null : _localized(map, locale, fallbackLocale);
  }

  String? clipFor(String surface, {String? particle}) {
    if (particle != null && particle.isNotEmpty) {
      final combined = clips['$surface+$particle'];
      if (combined != null) return combined;
    }
    return clips[surface];
  }
}
