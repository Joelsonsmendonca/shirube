import 'dart:math';

import '../srs/fsrs.dart';
import 'mini_words.dart';
import 'models.dart';

enum FixationPhase { recognition, miniWords, shuffledWrite }

sealed class FixationStep {
  const FixationStep();

  FixationPhase get phase;
}

/// Shuffled sound <-> kana recognition prompt inside a batch fixation round.
final class RecognitionFixationStep extends FixationStep {
  const RecognitionFixationStep({
    required this.item,
    required this.choices,
    required this.audioPrompt,
  });

  final StudyItem item;
  final List<StudyItem> choices;
  final bool audioPrompt;

  @override
  FixationPhase get phase => FixationPhase.recognition;
}

/// Introduces an unseen real word (visual cue, reading, audio, and meaning)
/// before testing it inside a batch fixation round.
final class MiniWordIntroStep extends FixationStep {
  const MiniWordIntroStep({required this.word});

  final WordEntry word;

  @override
  FixationPhase get phase => FixationPhase.miniWords;
}

/// Read a real word built strictly from known symbols + this batch.
final class MiniWordFixationStep extends FixationStep {
  const MiniWordFixationStep({
    required this.word,
    required this.distractorWords,
  });

  final WordEntry word;
  final List<WordEntry> distractorWords;

  @override
  FixationPhase get phase => FixationPhase.miniWords;

  String correctMeaningFor(String locale) => word.translationFor(locale);

  List<String> optionsFor(String locale) {
    final seen = <String>{};
    final out = <String>[];
    for (final w in <WordEntry>[word, ...distractorWords]) {
      final text = w.translationFor(locale);
      if (seen.add(text)) out.add(text);
    }
    out.sort();
    return List<String>.unmodifiable(out);
  }

  /// Convenience accessor for default locale checks in tests.
  List<String> get options => optionsFor('pt-BR');
}

/// Freehand recall of each batch item in a shuffled order after recognition.
final class WriteFixationStep extends FixationStep {
  const WriteFixationStep({required this.item});

  final StudyItem item;

  @override
  FixationPhase get phase => FixationPhase.shuffledWrite;
}

/// Closing 60-90s fixation round after learning a batch in Kana Studio:
/// 1. Shuffled recognition (audio -> kana and kana -> reading),
/// 2. Up to 4 real mini-words using symbols from this batch,
/// 3. Shuffled freehand recall.
/// Any mistake requeues 2-3 steps ahead within the same phase until mastered.
class BatchFixationSession {
  BatchFixationSession._(this._queue);

  factory BatchFixationSession.build({
    required List<StudyItem> batchItems,
    required List<StudyItem> distractorPool,
    required Set<String> knownSymbols,
    required List<WordEntry> words,
    Set<String> knownWordIds = const <String>{},
    List<StudyItem> previousItems = const <StudyItem>[],
    Map<String, FsrsCard> cards = const <String, FsrsCard>{},
    int maxInterleave = 3,
    Random? random,
  }) {
    final rng = random ?? Random();
    final queue = <FixationStep>[];

    // Cumulative interleaving: pull up to [maxInterleave] previously studied
    // items from earlier batches (prioritizing high lapses / low stability)
    // so earlier rows stay sharp as new rows are learned.
    final batchIds = batchItems.map((i) => i.id).toSet();
    final priorCandidates =
        previousItems.where((i) => !batchIds.contains(i.id)).toList();
    priorCandidates.shuffle(rng);
    priorCandidates.sort((a, b) {
      final ca = cards[a.id];
      final cb = cards[b.id];
      if (ca == null && cb == null) return 0;
      if (ca == null) return 1;
      if (cb == null) return -1;
      final lapseCmp = cb.lapses.compareTo(ca.lapses);
      if (lapseCmp != 0) return lapseCmp;
      return ca.stability.compareTo(cb.stability);
    });
    final interleaved = priorCandidates.take(maxInterleave).toList();
    final combinedForPractice = <StudyItem>[...batchItems, ...interleaved];

    // Phase 1: Shuffled recognition for the batch + interleaved prior items.
    final recItems = List<StudyItem>.of(combinedForPractice)..shuffle(rng);
    for (var i = 0; i < recItems.length; i++) {
      final item = recItems[i];
      final choices = _pickDistractors(
        target: item,
        primaryPool: combinedForPractice,
        fallbackPool: distractorPool,
        count: 4,
        rng: rng,
      );
      queue.add(RecognitionFixationStep(
        item: item,
        choices: choices,
        // Visual reading first (see kana -> pick sound), alternating with audio.
        audioPrompt: i.isOdd,
      ));
    }

    // Phase 2: Up to 4 real mini-words unlocked by knownSymbols U batch that
    // actually contain at least one symbol from this batch.
    final batchSymbols = batchItems.map((i) => i.symbol).toSet();
    final combinedKnown = <String>{...knownSymbols, ...batchSymbols};
    final unlockable = MiniWordUnlocker.unlockableWords(
      words: words,
      knownSymbols: combinedKnown,
    );
    final relevant = unlockable
        .where((w) => batchSymbols.any(w.text.contains))
        .toList()
      ..shuffle(rng);
    final pickedWords = relevant.take(4).toList();
    final wordDistractorSource = unlockable.length >= 4 ? unlockable : words;
    final quizSteps = <MiniWordFixationStep>[];
    for (final word in pickedWords) {
      final others = wordDistractorSource.where((w) => w.id != word.id).toList()
        ..shuffle(rng);
      if (others.isEmpty) continue;
      if (!knownWordIds.contains(word.id)) {
        queue.add(MiniWordIntroStep(word: word));
      }
      quizSteps.add(MiniWordFixationStep(
        word: word,
        distractorWords: others.take(3).toList(),
      ));
    }
    queue.addAll(quizSteps);

    // Phase 3: Shuffled freehand write of batch + interleaved prior items.
    final writeItems = List<StudyItem>.of(combinedForPractice)..shuffle(rng);
    if (writeItems.length > 1 && _sameOrder(writeItems, combinedForPractice)) {
      writeItems.add(writeItems.removeAt(0));
    }
    for (final item in writeItems) {
      queue.add(WriteFixationStep(item: item));
    }

    return BatchFixationSession._(queue);
  }

  static const int _requeueOffset = 2;

  final List<FixationStep> _queue;
  int _completedCount = 0;
  int _attemptCount = 0;

  FixationStep? get currentStep => _queue.isEmpty ? null : _queue.first;

  FixationPhase get phase =>
      _queue.isEmpty ? FixationPhase.shuffledWrite : _queue.first.phase;

  bool get isComplete => _queue.isEmpty;

  int get remainingCount => _queue.length;

  int get completedCount => _completedCount;

  bool get hasStartedProgress => _attemptCount > 0;

  int get totalSteps => _completedCount + _queue.length;

  /// Records the outcome of the current step. On a mistake, the step is
  /// reinserted 2 positions ahead within the same phase so it returns before
  /// the learner leaves the phase.
  void recordOutcome({required bool correct}) {
    if (_queue.isEmpty) return;
    _attemptCount += 1;
    final step = _queue.removeAt(0);
    if (correct) {
      _completedCount += 1;
      return;
    }

    var phaseEnd = 0;
    while (phaseEnd < _queue.length && _queue[phaseEnd].phase == step.phase) {
      phaseEnd += 1;
    }
    final insertAt = min(_requeueOffset, phaseEnd);
    _queue.insert(insertAt, step);
  }

  static List<StudyItem> _pickDistractors({
    required StudyItem target,
    required List<StudyItem> primaryPool,
    required List<StudyItem> fallbackPool,
    required int count,
    required Random rng,
  }) {
    final chosen = <StudyItem>[target];
    final seenIds = <String>{target.id};
    final seenReadings = <String>{target.reading};

    void pullFrom(List<StudyItem> pool) {
      final candidates = List<StudyItem>.of(pool)..shuffle(rng);
      for (final item in candidates) {
        if (chosen.length >= count) break;
        if (seenIds.contains(item.id) || seenReadings.contains(item.reading)) {
          continue;
        }
        seenIds.add(item.id);
        seenReadings.add(item.reading);
        chosen.add(item);
      }
    }

    pullFrom(primaryPool);
    if (chosen.length < count) pullFrom(fallbackPool);
    chosen.shuffle(rng);
    return List<StudyItem>.unmodifiable(chosen);
  }

  static bool _sameOrder(List<StudyItem> a, List<StudyItem> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }
}
