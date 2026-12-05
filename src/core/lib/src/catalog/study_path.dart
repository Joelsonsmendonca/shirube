enum StudyStageKind { hiragana, katakana, words, grammar, kanji }

class StudyStage {
  const StudyStage({
    required this.kind,
    required this.done,
    required this.total,
    required this.available,
  });

  final StudyStageKind kind;
  final int done;
  final int total;
  final bool available;

  bool get comingSoon => total == 0;
  bool get completed => !comingSoon && done >= total;
}

class StudyPath {
  const StudyPath._(this.stages, this.currentIndex);

  /// Each argument is (done, total). Kanji stay closed until both kana scripts
  /// are finished, so home never offers two new things at once.
  factory StudyPath.compute({
    required (int, int) hiragana,
    required (int, int) katakana,
    required (int, int) words,
    required (int, int) grammar,
    required (int, int) kanji,
  }) {
    StudyStage stage(StudyStageKind kind, (int, int) p, bool available) =>
        StudyStage(
          kind: kind,
          done: p.$1 > p.$2 ? p.$2 : p.$1,
          total: p.$2,
          available: available,
        );
    final hira = stage(StudyStageKind.hiragana, hiragana, true);
    final kata = stage(StudyStageKind.katakana, katakana, true);
    final stages = <StudyStage>[
      hira,
      kata,
      stage(StudyStageKind.words, words, true),
      stage(StudyStageKind.grammar, grammar, true),
      stage(StudyStageKind.kanji, kanji, hira.completed && kata.completed),
    ];
    final current = stages.indexWhere((s) => !s.completed);
    return StudyPath._(
      List<StudyStage>.unmodifiable(stages),
      current == -1 ? stages.length - 1 : current,
    );
  }

  final List<StudyStage> stages;
  final int currentIndex;

  StudyStage get current => stages[currentIndex];
}
