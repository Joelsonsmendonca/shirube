import 'package:meta/meta.dart';

import '../i18n/locale_registry.dart';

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
  }) : mnemonics = Map<String, String>.unmodifiable(mnemonics);

  final String id;
  final String language;
  final String script;
  final String category;
  final String symbol;
  final String reading;
  final String groupId;
  final Map<String, String> mnemonics;
  final String? kanjiVgFile;

  String mnemonicFor(String locale, {String fallbackLocale = 'en'}) =>
      LocaleRegistry.resolveLocalizedMap(
        mnemonics,
        locale,
        fallbackLocale: fallbackLocale,
      );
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
  });

  final String id;
  final String language;
  final String script;
  final String text;
  final String reading;
  final Map<String, String> translations;

  String translationFor(String locale, {String fallbackLocale = 'en'}) =>
      LocaleRegistry.resolveLocalizedMap(
        translations,
        locale,
        fallbackLocale: fallbackLocale,
      );
}

@immutable
class GrammarToken {
  const GrammarToken({
    required this.surface,
    required this.gloss,
  });

  final String surface;
  final Map<String, String> gloss;

  String glossFor(String locale, {String fallbackLocale = 'en'}) =>
      LocaleRegistry.resolveLocalizedMap(
        gloss,
        locale,
        fallbackLocale: fallbackLocale,
      );
}

@immutable
class GrammarExample {
  const GrammarExample({
    required this.sentence,
    required this.tokens,
    required this.translations,
  });

  final String sentence;
  final List<GrammarToken> tokens;
  final Map<String, String> translations;

  String translationFor(String locale, {String fallbackLocale = 'en'}) =>
      LocaleRegistry.resolveLocalizedMap(
        translations,
        locale,
        fallbackLocale: fallbackLocale,
      );
}

@immutable
class GrammarDrill {
  const GrammarDrill({
    required this.srsItemId,
    required this.prompt,
    required this.options,
    required this.correctOption,
  });

  final String srsItemId;
  final Map<String, String> prompt;
  final List<String> options;
  final String correctOption;

  String promptFor(String locale, {String fallbackLocale = 'en'}) =>
      LocaleRegistry.resolveLocalizedMap(
        prompt,
        locale,
        fallbackLocale: fallbackLocale,
      );
}

@immutable
class GrammarLesson {
  const GrammarLesson({
    required this.id,
    required this.language,
    required this.level,
    required this.order,
    required this.titles,
    required this.explanations,
    required this.examples,
    required this.drills,
  });

  final String id;
  final String language;
  final String level;
  final int order;
  final Map<String, String> titles;
  final Map<String, String> explanations;
  final List<GrammarExample> examples;
  final List<GrammarDrill> drills;

  String titleFor(String locale, {String fallbackLocale = 'en'}) =>
      LocaleRegistry.resolveLocalizedMap(
        titles,
        locale,
        fallbackLocale: fallbackLocale,
      );

  String explanationFor(String locale, {String fallbackLocale = 'en'}) =>
      LocaleRegistry.resolveLocalizedMap(
        explanations,
        locale,
        fallbackLocale: fallbackLocale,
      );
}
