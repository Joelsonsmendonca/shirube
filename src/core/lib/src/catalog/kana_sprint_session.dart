import 'dart:math';

import '../srs/fsrs.dart';
import 'models.dart';

enum KanaSprintScope { allStudied, hiragana, katakana, weakPoints }

final class KanaSprintQuestion {
  const KanaSprintQuestion({
    required this.item,
    required this.choices,
    required this.audioPrompt,
  });

  final StudyItem item;
  final List<StudyItem> choices;
  final bool audioPrompt;
}

/// Fast 1-2 minute reading sprint (kana <-> sound) built strictly from
/// studied characters. Alternates visual reading first (see kana -> pick sound)
/// and audio recognition (hear sound -> pick kana), requeuing mistakes 2 cards
/// ahead until answered right.
class KanaSprintSession {
  KanaSprintSession._(this._queue);

  factory KanaSprintSession.build({
    required List<StudyItem> studiedItems,
    required List<StudyItem> distractorPool,
    Map<String, FsrsCard> cards = const <String, FsrsCard>{},
    KanaSprintScope scope = KanaSprintScope.allStudied,
    int questionCount = 16,
    Random? random,
  }) {
    final rng = random ?? Random();
    final filtered = studiedItems.where((item) {
      return switch (scope) {
        KanaSprintScope.hiragana => item.script == 'hiragana',
        KanaSprintScope.katakana => item.script == 'katakana',
        KanaSprintScope.allStudied ||
        KanaSprintScope.weakPoints =>
          item.script == 'hiragana' || item.script == 'katakana',
      };
    }).toList();

    if (filtered.isEmpty) {
      return KanaSprintSession._(<KanaSprintQuestion>[]);
    }

    final prioritized = List<StudyItem>.of(filtered);
    if (scope == KanaSprintScope.weakPoints) {
      prioritized.sort((a, b) {
        final ca = cards[a.id];
        final cb = cards[b.id];
        if (ca == null && cb == null) return 0;
        if (ca == null) return 1;
        if (cb == null) return -1;
        final lapseCmp = cb.lapses.compareTo(ca.lapses);
        if (lapseCmp != 0) return lapseCmp;
        final stabCmp = ca.stability.compareTo(cb.stability);
        if (stabCmp != 0) return stabCmp;
        return cb.difficulty.compareTo(ca.difficulty);
      });
    } else {
      prioritized.shuffle(rng);
    }

    final targetCount = max(1, min(questionCount, max(filtered.length * 2, 8)));
    final selected = <StudyItem>[];
    var cursor = 0;
    while (selected.length < targetCount) {
      if (cursor >= prioritized.length) {
        prioritized.shuffle(rng);
        cursor = 0;
      }
      final candidate = prioritized[cursor++];
      if (selected.isNotEmpty &&
          prioritized.length > 1 &&
          selected.last.id == candidate.id) {
        continue;
      }
      selected.add(candidate);
    }

    final pool = distractorPool.isNotEmpty ? distractorPool : filtered;
    final queue = <KanaSprintQuestion>[];
    for (var i = 0; i < selected.length; i++) {
      final item = selected[i];
      final choices = _pickChoices(
        target: item,
        primaryPool: filtered,
        fallbackPool: pool,
        rng: rng,
      );
      queue.add(KanaSprintQuestion(
        item: item,
        choices: choices,
        // Start with visual-to-sound recall (seeing く -> picking "ku").
        audioPrompt: i.isOdd,
      ));
    }

    return KanaSprintSession._(queue);
  }

  static const int _requeueOffset = 2;

  final List<KanaSprintQuestion> _queue;
  int _completedCount = 0;
  int _mistakeCount = 0;
  int _usedHintCount = 0;

  bool get isEmpty => _completedCount == 0 && _queue.isEmpty;

  bool get isComplete => _queue.isEmpty;

  KanaSprintQuestion? get current => _queue.isEmpty ? null : _queue.first;

  int get completedCount => _completedCount;

  int get remainingCount => _queue.length;

  int get totalCount => _completedCount + _queue.length;

  int get mistakeCount => _mistakeCount;

  int get usedHintCount => _usedHintCount;

  void recordAnswer({required bool correct, bool usedHint = false}) {
    if (_queue.isEmpty) return;
    if (usedHint) _usedHintCount += 1;
    final step = _queue.removeAt(0);
    if (correct) {
      _completedCount += 1;
      return;
    }
    _mistakeCount += 1;
    final insertAt = min(_requeueOffset, _queue.length);
    _queue.insert(insertAt, step);
  }

  static List<StudyItem> _pickChoices({
    required StudyItem target,
    required List<StudyItem> primaryPool,
    required List<StudyItem> fallbackPool,
    required Random rng,
  }) {
    final chosen = <StudyItem>[target];
    final seenReadings = <String>{target.reading};
    final targetRunes = target.symbol.runes.length;

    void pull(Iterable<StudyItem> source) {
      final list = source.where((i) => i.id != target.id).toList()
        ..shuffle(rng);
      for (final item in list) {
        if (chosen.length >= 4) break;
        if (seenReadings.add(item.reading)) chosen.add(item);
      }
    }

    // Prefer already-studied kanas of the same script first so the learner must
    // actively distinguish known symbols instead of guessing against exotic yoon.
    pull(primaryPool.where((i) => i.script == target.script));
    if (chosen.length < 4) {
      pull(fallbackPool.where((i) =>
          i.script == target.script && i.symbol.runes.length == targetRunes));
    }
    if (chosen.length < 4) {
      pull(fallbackPool.where((i) => i.script == target.script));
    }
    if (chosen.length < 4) {
      pull(fallbackPool);
    }
    chosen.shuffle(rng);
    return List<StudyItem>.unmodifiable(chosen);
  }
}
