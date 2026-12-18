import 'dart:math';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

void main() {
  final catalog = JapaneseKanaCatalog.build();
  final batch = catalog.batches.firstWhere((b) => b.script == 'hiragana');
  final items = [
    for (final id in batch.itemIds) catalog.items.firstWhere((i) => i.id == id),
  ];

  test('the studio reports which of its four phases is running, one to four',
      () {
    final session = KanaStudioSession.build(
      batchItems: items,
      distractorPool:
          catalog.items.where((i) => i.script == 'hiragana').toList(),
      random: Random(3),
    );
    final seen = <int>[];
    KanaStudioPhase? last;
    while (!session.isComplete) {
      if (session.phase != last) {
        seen.add(session.phaseNumber);
        last = session.phase;
      }
      if (session.phase == KanaStudioPhase.visualCue) {
        session.advanceVisualCue();
      } else if (session.phase == KanaStudioPhase.cueCheck) {
        session.recordCueCheck(correct: true);
      } else if (session.phase == KanaStudioPhase.guided) {
        session.advanceGuided();
      } else {
        session.recordFreehand(again: false);
      }
    }
    expect(seen, [1, 2, 3, 4]);
  });
}
