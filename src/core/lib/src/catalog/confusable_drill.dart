import 'dart:math' as math;

import 'package:meta/meta.dart';

import 'models.dart';

@immutable
class ConfusableDrillQuestion {
  const ConfusableDrillQuestion({
    required this.target,
    required this.options,
    required this.groupHint,
  });

  final StudyItem target;
  final List<StudyItem> options;
  final String groupHint;
}

/// Generates fast, focused recognition rounds from classic confusable Hiragana & Katakana groups.
class ConfusablePairsDrill {
  static const List<List<String>> _classicSymbolGroups = <List<String>>[
    <String>['あ', 'お'],
    <String>['ぬ', 'め'],
    <String>['わ', 'れ', 'ね'],
    <String>['さ', 'き', 'ち'],
    <String>['は', 'ほ', 'ま'],
    <String>['る', 'ろ'],
    <String>['シ', 'ツ'],
    <String>['ソ', 'ン'],
    <String>['ク', 'ケ', 'タ'],
    <String>['コ', 'ユ', 'ヨ'],
    <String>['ウ', 'ワ', 'フ'],
    <String>['ア', 'マ'],
  ];

  static List<ConfusableDrillQuestion> buildRound({
    required StudyCatalog catalog,
    int maxQuestions = 10,
    int? seed,
    String? scriptFilter,
    Set<String>? studiedSymbols,
    bool includeUnstudied = false,
  }) {
    final bySymbol = <String, StudyItem>{
      for (final item in catalog.items) item.symbol: item,
    };

    final rng = math.Random(seed);
    final scriptGroups = <List<StudyItem>>[];
    for (final rawGroup in _classicSymbolGroups) {
      final resolved = rawGroup
          .map((s) => bySymbol[s])
          .whereType<StudyItem>()
          .where((item) => scriptFilter == null || item.script == scriptFilter)
          .toList();
      if (resolved.length >= 2) {
        scriptGroups.add(resolved);
      }
    }

    if (scriptGroups.isEmpty) return const <ConfusableDrillQuestion>[];

    List<List<StudyItem>> groups = scriptGroups;
    if (studiedSymbols != null && !includeUnstudied) {
      final fullyStudied = scriptGroups
          .where((g) => g.every((item) => studiedSymbols.contains(item.symbol)))
          .toList();
      if (fullyStudied.isNotEmpty) {
        groups = fullyStudied;
      } else {
        final partial = scriptGroups
            .where((g) => g.any((item) => studiedSymbols.contains(item.symbol)))
            .toList();
        groups = partial
            .map((g) => g
                .where((item) => studiedSymbols.contains(item.symbol))
                .toList())
            .where((g) => g.length >= 2)
            .toList();
      }
    }

    if (groups.isEmpty) return const <ConfusableDrillQuestion>[];

    final pool = <ConfusableDrillQuestion>[];
    for (final group in groups) {
      final groupHint = group.map((i) => i.symbol).join(' · ');
      for (final target in group) {
        final opts = List<StudyItem>.from(group)..shuffle(rng);
        pool.add(
          ConfusableDrillQuestion(
            target: target,
            options: List<StudyItem>.unmodifiable(opts),
            groupHint: groupHint,
          ),
        );
      }
    }

    pool.shuffle(rng);
    return pool.take(math.min(maxQuestions, pool.length)).toList();
  }
}
