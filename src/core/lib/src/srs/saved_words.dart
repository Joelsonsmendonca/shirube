import 'package:meta/meta.dart';

import '../errors/domain_error.dart';
import 'civil_date.dart';

/// Highlight state of a vocabulary word inside a reading passage.
enum TokenStudyHighlight { none, studying, missed }

/// A word saved from a reading story into the learner's spaced-repetition queue.
///
/// Removing sets [removed] to true instead of deleting FSRS review history so
/// append-only review logs stay intact and multi-device sync never resurrects a
/// removed word. Re-saving sets [removed] back to false and resumes the word's
/// prior FSRS state.
@immutable
class SavedWordEntry {
  const SavedWordEntry({
    required this.wordId,
    required this.savedLocalDate,
    required this.updatedAtUtc,
    this.removed = false,
    this.sourceReadingId,
  });

  final String wordId;
  final CivilDate savedLocalDate;
  final DateTime updatedAtUtc;
  final bool removed;
  final String? sourceReadingId;

  static const Set<String> allowedJsonKeys = <String>{
    'wordId',
    'savedLocalDate',
    'updatedAtUtc',
    'removed',
    'sourceReadingId',
  };

  Map<String, Object?> toJson() => <String, Object?>{
        'wordId': wordId,
        'savedLocalDate': savedLocalDate.toIsoDate(),
        'updatedAtUtc': updatedAtUtc.toUtc().toIso8601String(),
        'removed': removed,
        if (sourceReadingId != null) 'sourceReadingId': sourceReadingId,
      };

  static int compareForMerge(SavedWordEntry a, SavedWordEntry b) {
    final time = a.updatedAtUtc.compareTo(b.updatedAtUtc);
    if (time != 0) return time;
    final removed = a.removed == b.removed ? 0 : (a.removed ? 1 : -1);
    if (removed != 0) return removed;
    final day = b.savedLocalDate.compareTo(a.savedLocalDate);
    if (day != 0) return day;
    return (a.sourceReadingId ?? '').compareTo(b.sourceReadingId ?? '');
  }

  static SavedWordEntry parseJson(
    Object? raw, {
    required String unknownFieldCode,
    required String invalidFieldCode,
    String fieldPrefix = 'savedWords',
  }) {
    if (raw is! Map<String, Object?>) {
      throw DomainError(
          invalidFieldCode, <String, Object?>{'field': fieldPrefix});
    }
    for (final key in raw.keys) {
      if (!allowedJsonKeys.contains(key)) {
        throw DomainError(
            unknownFieldCode, <String, Object?>{'field': '$fieldPrefix.$key'});
      }
    }

    final wordId = raw['wordId'];
    final savedDateRaw = raw['savedLocalDate'];
    final updatedAtRaw = raw['updatedAtUtc'];
    final removedRaw = raw['removed'];
    final sourceRaw = raw['sourceReadingId'];

    final updatedAt =
        updatedAtRaw is String ? DateTime.tryParse(updatedAtRaw) : null;
    if (wordId is! String ||
        wordId.trim().isEmpty ||
        savedDateRaw is! String ||
        updatedAt == null ||
        removedRaw is! bool ||
        (sourceRaw != null &&
            (sourceRaw is! String || sourceRaw.trim().isEmpty))) {
      throw DomainError(
          invalidFieldCode, <String, Object?>{'field': fieldPrefix});
    }

    final CivilDate savedDate;
    try {
      savedDate = CivilDate.parse(savedDateRaw);
    } on Object {
      throw DomainError(invalidFieldCode,
          <String, Object?>{'field': '$fieldPrefix.savedLocalDate'});
    }

    return SavedWordEntry(
      wordId: wordId,
      savedLocalDate: savedDate,
      updatedAtUtc: updatedAt.toUtc(),
      removed: removedRaw,
      sourceReadingId: sourceRaw as String?,
    );
  }
}

/// Deterministic last-write-wins merger for saved reading words.
class SavedWordsMerger {
  static List<SavedWordEntry> merge(
    List<SavedWordEntry> local,
    List<SavedWordEntry> remote,
  ) {
    final byId = <String, SavedWordEntry>{};
    for (final entry in <SavedWordEntry>[...local, ...remote]) {
      final existing = byId[entry.wordId];
      if (existing == null || _shouldReplace(existing, entry)) {
        byId[entry.wordId] = entry;
      }
    }
    final out = byId.values.toList()
      ..sort((a, b) => a.wordId.compareTo(b.wordId));
    return List<SavedWordEntry>.unmodifiable(out);
  }

  static bool _shouldReplace(
          SavedWordEntry current, SavedWordEntry candidate) =>
      SavedWordEntry.compareForMerge(candidate, current) > 0;
}
