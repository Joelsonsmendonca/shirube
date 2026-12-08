import 'dart:math';

import 'models.dart';

class PlacementQuestion {
  const PlacementQuestion({
    required this.target,
    required this.options,
    required this.audioPrompt,
  });

  final StudyItem target;
  final List<StudyItem> options;
  final bool audioPrompt;
}

/// Quick 10-question placement test letting learners who already know Hiragana
/// or Katakana unlock Kanji and skip straight ahead without friction.
class PlacementQuiz {
  const PlacementQuiz._({
    required this.script,
    required this.questions,
  });

  static const int defaultQuestionCount = 10;
  static const double passThreshold = 0.8;

  final String script;
  final List<PlacementQuestion> questions;

  static bool passed({required int correct, required int total}) {
    if (total <= 0) return false;
    return (correct / total) >= passThreshold;
  }

  factory PlacementQuiz.build({
    required StudyCatalog catalog,
    required String script,
    int questionCount = defaultQuestionCount,
    Random? random,
  }) {
    final rng = random ?? Random();
    final scriptItems = catalog.items
        .where((i) => i.script == script && i.symbol.runes.length == 1)
        .toList();
    if (scriptItems.isEmpty) {
      return PlacementQuiz._(
        script: script,
        questions: const <PlacementQuestion>[],
      );
    }

    // Spread picks across basic rows so the quiz tests broad script mastery.
    final shuffled = List<StudyItem>.of(scriptItems)..shuffle(rng);
    final chosen = <StudyItem>[];
    final usedReadings = <String>{};
    for (final item in shuffled) {
      if (chosen.length >= questionCount) break;
      if (usedReadings.add(item.reading)) chosen.add(item);
    }

    final audioCount = chosen.length ~/ 2;
    final questions = <PlacementQuestion>[];
    for (var i = 0; i < chosen.length; i++) {
      final target = chosen[i];
      final options = <StudyItem>[target];
      final seenReadings = <String>{target.reading};
      final pool = List<StudyItem>.of(scriptItems)..shuffle(rng);
      for (final candidate in pool) {
        if (options.length >= 4) break;
        if (candidate.id == target.id ||
            seenReadings.contains(candidate.reading)) {
          continue;
        }
        seenReadings.add(candidate.reading);
        options.add(candidate);
      }
      options.shuffle(rng);
      questions.add(PlacementQuestion(
        target: target,
        options: List<StudyItem>.unmodifiable(options),
        audioPrompt: i < audioCount,
      ));
    }

    return PlacementQuiz._(
      script: script,
      questions: List<PlacementQuestion>.unmodifiable(questions),
    );
  }
}
