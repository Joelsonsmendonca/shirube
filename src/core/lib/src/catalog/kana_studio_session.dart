import 'dart:math';

import 'models.dart';

enum KanaStudioPhase { visualCue, cueCheck, guided, freehand }

/// Phased Kana Studio state machine for a batch:
/// 1. Full-screen visual cues for all items in batch order,
/// 2. Shuffled visual-reading mini-check (see kana -> pick sound, requeuing
///    mistakes) so symbols stick before tracing begins,
/// 3. Guided KanjiVG tracing for all items in batch order,
/// 4. Shuffled freehand write from memory (separated from guided by the other
///    characters in the batch, requeuing Again until recalled).
class KanaStudioSession {
  KanaStudioSession._({
    required List<StudyItem> batchItems,
    required List<StudyItem> distractorPool,
    required Random rng,
    KanaStudioPhase initialPhase = KanaStudioPhase.visualCue,
  })  : _batchItems = List<StudyItem>.unmodifiable(batchItems),
        _distractorPool = distractorPool,
        _rng = rng,
        _phase = initialPhase {
    _visualCueQueue.addAll(batchItems);
    _cueCheckQueue.addAll(_shuffledDistinct(batchItems, rng));
    _guidedQueue.addAll(batchItems);
    _freehandQueue.addAll(_shuffledDistinct(batchItems, rng));
  }

  factory KanaStudioSession.build({
    required List<StudyItem> batchItems,
    required List<StudyItem> distractorPool,
    Random? random,
    KanaStudioPhase initialPhase = KanaStudioPhase.visualCue,
  }) {
    return KanaStudioSession._(
      batchItems: batchItems,
      distractorPool: distractorPool,
      rng: random ?? Random(),
      initialPhase: initialPhase,
    );
  }

  static const int _requeueOffset = 2;

  final List<StudyItem> _batchItems;
  final List<StudyItem> _distractorPool;
  final Random _rng;

  KanaStudioPhase _phase;
  int _visualCueIndex = 0;
  final List<StudyItem> _visualCueQueue = <StudyItem>[];
  final List<StudyItem> _cueCheckQueue = <StudyItem>[];
  int _cueCheckDone = 0;
  int _guidedIndex = 0;
  final List<StudyItem> _guidedQueue = <StudyItem>[];
  final List<StudyItem> _freehandQueue = <StudyItem>[];
  int _freehandDone = 0;
  bool _complete = false;

  KanaStudioPhase get phase => _phase;

  int get phaseNumber => switch (_phase) {
        KanaStudioPhase.visualCue => 1,
        KanaStudioPhase.cueCheck => 2,
        KanaStudioPhase.guided => 3,
        KanaStudioPhase.freehand => 4,
      };

  static const int phaseCount = 4;

  bool get isComplete => _complete;

  int get batchLength => _batchItems.length;

  bool get canGoBack => switch (_phase) {
        KanaStudioPhase.visualCue => _visualCueIndex > 0,
        KanaStudioPhase.cueCheck => _cueCheckDone == 0,
        KanaStudioPhase.guided => _guidedIndex > 0,
        KanaStudioPhase.freehand => false,
      };

  bool get hasStartedProgress =>
      _phase != KanaStudioPhase.visualCue || _visualCueIndex > 0;

  StudyItem get currentItem => switch (_phase) {
        KanaStudioPhase.visualCue => _visualCueQueue[_visualCueIndex],
        KanaStudioPhase.cueCheck => _cueCheckQueue.first,
        KanaStudioPhase.guided => _guidedQueue[_guidedIndex],
        KanaStudioPhase.freehand => _freehandQueue.first,
      };

  int get phaseCurrentIndex => switch (_phase) {
        KanaStudioPhase.visualCue => _visualCueIndex + 1,
        KanaStudioPhase.cueCheck =>
          min(_cueCheckDone + 1, _cueCheckDone + _cueCheckQueue.length),
        KanaStudioPhase.guided => _guidedIndex + 1,
        KanaStudioPhase.freehand =>
          min(_freehandDone + 1, _freehandDone + _freehandQueue.length),
      };

  int get phaseTotal => switch (_phase) {
        KanaStudioPhase.visualCue => _visualCueQueue.length,
        KanaStudioPhase.cueCheck => _cueCheckDone + _cueCheckQueue.length,
        KanaStudioPhase.guided => _guidedQueue.length,
        KanaStudioPhase.freehand => _freehandDone + _freehandQueue.length,
      };

  double get overallProgress {
    final totalUnits = max(1, _batchItems.length * 4);
    final doneUnits = switch (_phase) {
      KanaStudioPhase.visualCue => _visualCueIndex,
      KanaStudioPhase.cueCheck => _batchItems.length + _cueCheckDone,
      KanaStudioPhase.guided => _batchItems.length * 2 + _guidedIndex,
      KanaStudioPhase.freehand =>
        _complete ? totalUnits : _batchItems.length * 3 + _freehandDone,
    };
    return (doneUnits / totalUnits).clamp(0.0, 1.0);
  }

  List<StudyItem> cueCheckChoices() {
    final target = currentItem;
    final chosen = <StudyItem>[target];
    final seenIds = <String>{target.id};
    final seenReadings = <String>{target.reading};

    void pull(List<StudyItem> pool) {
      final list = List<StudyItem>.of(pool)..shuffle(_rng);
      for (final item in list) {
        if (chosen.length >= 4) break;
        if (seenIds.contains(item.id) || seenReadings.contains(item.reading)) {
          continue;
        }
        seenIds.add(item.id);
        seenReadings.add(item.reading);
        chosen.add(item);
      }
    }

    pull(_batchItems);
    if (chosen.length < 4) pull(_distractorPool);
    chosen.shuffle(_rng);
    return List<StudyItem>.unmodifiable(chosen);
  }

  void goBack() {
    switch (_phase) {
      case KanaStudioPhase.visualCue:
        if (_visualCueIndex > 0) _visualCueIndex -= 1;
      case KanaStudioPhase.cueCheck:
        if (_cueCheckDone == 0 && _visualCueQueue.isNotEmpty) {
          _phase = KanaStudioPhase.visualCue;
          _visualCueIndex = _visualCueQueue.length - 1;
        }
      case KanaStudioPhase.guided:
        if (_guidedIndex > 0) _guidedIndex -= 1;
      case KanaStudioPhase.freehand:
        break;
    }
  }

  void advanceVisualCue() {
    if (_phase != KanaStudioPhase.visualCue) return;
    if (_visualCueIndex + 1 < _visualCueQueue.length) {
      _visualCueIndex += 1;
    } else if (_batchItems.length >= 2) {
      _phase = KanaStudioPhase.cueCheck;
    } else {
      _phase = KanaStudioPhase.guided;
    }
  }

  void recordCueCheck({required bool correct}) {
    if (_phase != KanaStudioPhase.cueCheck || _cueCheckQueue.isEmpty) return;
    final item = _cueCheckQueue.removeAt(0);
    if (correct) {
      _cueCheckDone += 1;
      if (_cueCheckQueue.isEmpty) {
        _phase = KanaStudioPhase.guided;
      }
    } else {
      final insertAt = min(_requeueOffset, _cueCheckQueue.length);
      _cueCheckQueue.insert(insertAt, item);
    }
  }

  void advanceGuided() {
    if (_phase != KanaStudioPhase.guided) return;
    if (_guidedIndex + 1 < _guidedQueue.length) {
      _guidedIndex += 1;
    } else {
      _phase = KanaStudioPhase.freehand;
    }
  }

  void recordFreehand({required bool again}) {
    if (_phase != KanaStudioPhase.freehand || _freehandQueue.isEmpty) return;
    final item = _freehandQueue.removeAt(0);
    if (again) {
      final insertAt = min(_requeueOffset, _freehandQueue.length);
      _freehandQueue.insert(insertAt, item);
    } else {
      _freehandDone += 1;
      if (_freehandQueue.isEmpty) {
        _complete = true;
      }
    }
  }

  static List<StudyItem> _shuffledDistinct(List<StudyItem> items, Random rng) {
    final copy = List<StudyItem>.of(items)..shuffle(rng);
    if (copy.length > 1) {
      var same = true;
      for (var i = 0; i < copy.length; i++) {
        if (copy[i].id != items[i].id) {
          same = false;
          break;
        }
      }
      if (same) {
        copy.add(copy.removeAt(0));
      }
    }
    return copy;
  }
}
