import 'models.dart';
import 'word_drill.dart';

/// Resolves individual kana morae (basic, dakuten, yoon, katakana) to their
/// catalog entry and offline audio reading, degrading cleanly for non-audio
/// signs such as small っ or ー.
class KanaMoraLookup {
  KanaMoraLookup(StudyCatalog catalog)
      : _bySymbol = <String, StudyItem>{
          for (final item in catalog.items)
            if (item.script != 'kanji') item.symbol: item,
        };

  /// Kana whose printed serif form (NotoSerifJP) notably diverges from standard
  /// handwritten textbook strokes (KanjiVG), e.g. connected vs split bottom loop.
  static const Set<String> _printedVariantSymbols = <String>{
    'き',
    'ぎ',
    'さ',
    'ざ',
    'り',
    'ふ',
    'ぶ',
    'ぷ',
    'そ',
    'ぞ',
    'や',
    'も',
  };

  final Map<String, StudyItem> _bySymbol;

  String? readingForMora(String mora) => _bySymbol[mora]?.reading;

  StudyItem? studyItemForMora(String mora) => _bySymbol[mora];

  static bool hasPrintedVariantDifference(String symbol) =>
      _printedVariantSymbols.contains(symbol);
}

sealed class WordPracticeStep {
  const WordPracticeStep(this.word);

  final WordEntry word;
}

class WordExploreStep extends WordPracticeStep {
  const WordExploreStep(super.word);
}

class WordDrillStep extends WordPracticeStep {
  const WordDrillStep(super.word, this.drill, {this.retry = false});

  final WordDrill drill;
  final bool retry;
}

/// Guided, spoiler-free word practice session (either a single-word cycle or a
/// 5-word interleaved quick session). A word is only reported as completed once
/// every scheduled drill for it — including retries — has been answered right.
class WordPracticeSession {
  WordPracticeSession._({
    required List<WordEntry> targetWords,
    required List<WordPracticeStep> queue,
  })  : targetWords = List<WordEntry>.unmodifiable(targetWords),
        _queue = queue,
        _remainingDrills = <String, int>{} {
    for (final step in _queue) {
      if (step is WordDrillStep) {
        _remainingDrills[step.word.id] =
            (_remainingDrills[step.word.id] ?? 0) + 1;
      }
    }
  }

  /// Four-step cycle for one word: Explore -> Listen -> Build -> Context.
  /// One-mora words skip Build (3 steps total).
  factory WordPracticeSession.singleWord(
    WordEntry word, {
    required List<WordEntry> pool,
    List<WordEntry> fallbackPool = const <WordEntry>[],
    int seed = 0,
  }) {
    final steps = <WordPracticeStep>[
      WordExploreStep(word),
      WordDrillStep(
        word,
        WordDrill.ofKind(
          word,
          kind: WordDrillKind.listen,
          pool: pool,
          fallbackPool: fallbackPool,
          seed: seed,
        ),
      ),
      if (WordDrill.moraeForWord(word).length >= 2)
        WordDrillStep(
          word,
          WordDrill.ofKind(
            word,
            kind: WordDrillKind.build,
            pool: pool,
            fallbackPool: fallbackPool,
            seed: seed + 1,
          ),
        ),
      WordDrillStep(
        word,
        WordDrill.ofKind(
          word,
          kind: WordDrillKind.context,
          pool: pool,
          fallbackPool: fallbackPool,
          seed: seed + 2,
        ),
      ),
    ];
    return WordPracticeSession._(
      targetWords: <WordEntry>[word],
      queue: steps,
    );
  }

  /// Interleaved quick session of up to [maxWords] words across Listen, Build
  /// (when 2+ morae), and Context rounds so each word is recalled across gaps.
  factory WordPracticeSession.quickSession(
    List<WordEntry> targets, {
    required List<WordEntry> pool,
    List<WordEntry> fallbackPool = const <WordEntry>[],
    Set<String>? knownWordIds,
    int maxWords = 5,
    int seed = 0,
  }) {
    final selected = targets.take(maxWords).toList();
    final steps = <WordPracticeStep>[
      if (knownWordIds != null)
        for (final word in selected)
          if (!knownWordIds.contains(word.id)) WordExploreStep(word),
      for (var i = 0; i < selected.length; i++)
        WordDrillStep(
          selected[i],
          WordDrill.ofKind(
            selected[i],
            kind: i.isEven ? WordDrillKind.listen : WordDrillKind.read,
            pool: pool,
            fallbackPool: fallbackPool,
            seed: seed + i,
          ),
        ),
      for (var i = 0; i < selected.length; i++)
        if (WordDrill.moraeForWord(selected[i]).length >= 2)
          WordDrillStep(
            selected[i],
            WordDrill.ofKind(
              selected[i],
              kind: WordDrillKind.build,
              pool: pool,
              fallbackPool: fallbackPool,
              seed: seed + 10 + i,
            ),
          ),
      for (var i = 0; i < selected.length; i++)
        WordDrillStep(
          selected[i],
          WordDrill.ofKind(
            selected[i],
            kind: WordDrillKind.context,
            pool: pool,
            fallbackPool: fallbackPool,
            seed: seed + 20 + i,
          ),
        ),
    ];
    return WordPracticeSession._(targetWords: selected, queue: steps);
  }

  final List<WordEntry> targetWords;
  final List<WordPracticeStep> _queue;
  final Map<String, int> _remainingDrills;
  final Set<String> _wordsWithMistake = <String>{};
  final Set<String> _completedWordIds = <String>{};

  int _position = 0;
  bool? _answered;
  int _firstTryRight = 0;
  WordEntry? _justCompletedWord;

  int get position => _position;
  int get total => _queue.length;
  bool get finished => _position >= _queue.length;
  bool? get answered => _answered;
  int get firstTryRight => _firstTryRight;
  int get totalOriginalDrills =>
      _queue.where((s) => s is WordDrillStep && !s.retry).length;
  Set<String> get completedWordIds =>
      Set<String>.unmodifiable(_completedWordIds);

  /// Non-null immediately after answering the final remaining step for a word.
  WordEntry? get justCompletedWord => _justCompletedWord;

  WordPracticeStep get current {
    if (finished) throw StateError('The word practice session is finished.');
    return _queue[_position];
  }

  bool get isRetry => switch (current) {
        WordDrillStep(:final retry) => retry,
        WordExploreStep() => false,
      };

  bool get nextStepIsExplore =>
      _position + 1 < _queue.length && _queue[_position + 1] is WordExploreStep;

  bool get canGoBack =>
      !finished &&
      _position > 0 &&
      _answered == null &&
      _queue[_position - 1] is WordExploreStep;

  bool hadMistakeForWord(String wordId) => _wordsWithMistake.contains(wordId);

  bool answer({required bool correct}) {
    final step = current;
    if (step is! WordDrillStep) {
      throw StateError('Only a drill step takes an answer.');
    }
    if (_answered != null) throw StateError('Already answered.');

    _answered = correct;
    _justCompletedWord = null;
    final wordId = step.word.id;

    if (correct) {
      if (!step.retry) _firstTryRight++;
      final remaining = (_remainingDrills[wordId] ?? 1) - 1;
      _remainingDrills[wordId] = remaining;
      if (remaining <= 0 && _completedWordIds.add(wordId)) {
        _justCompletedWord = step.word;
      }
    } else {
      _wordsWithMistake.add(wordId);
      // Re-queue keeps remaining drill count unchanged so the word only
      // completes once the learner passes this retry.
      _queue.add(WordDrillStep(step.word, step.drill, retry: true));
    }
    return correct;
  }

  void previous() {
    if (!canGoBack) {
      throw StateError('Cannot go back from this step.');
    }
    _position--;
  }

  void next() {
    if (current is WordDrillStep && _answered == null) {
      throw StateError('Answer the current drill first.');
    }
    _answered = null;
    _justCompletedWord = null;
    _position++;
  }
}
