import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_core/shirube_core.dart';
import 'support/test_content.dart';

void main() {
  late MemoryLocalStore store;
  var now = DateTime(2026, 12, 5, 10);

  setUp(() {
    store = MemoryLocalStore();
    now = DateTime(2026, 12, 5, 10);
  });

  Future<AppController> launch() async {
    final c = AppController(
      content: testContent(),
      store: store,
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      clock: () => now,
    );
    await c.initialize();
    return c;
  }

  test('a fresh learner starts the path at hiragana with one batch to learn',
      () async {
    final c = await launch();
    expect(c.studyPath.current.kind, StudyStageKind.hiragana);
    expect(c.studyPath.current.total, 104);
    expect(c.dailyGoal.newTarget, 5);
    expect(c.dailyGoal.met, isFalse);
    expect(c.grammarStatuses.every((g) => !g.unlocked), isTrue);
  });

  test('learning the first batch meets the goal and moves the path', () async {
    final c = await launch();
    for (final id in c.activeBatch.itemIds) {
      await c.recordReview(itemId: id, rating: FsrsRating.good);
    }
    expect(c.studyPath.current.done, 5);
    expect(c.dailyGoal.met, isTrue);

    now = DateTime(2026, 12, 6, 0, 5);
    expect(c.dailyGoal.newLearnedToday, 0);
    expect(c.dailyGoal.met, isFalse);
  });

  test('practising a word right counts toward the words stage', () async {
    final c = await launch();
    for (final id in c.activeBatch.itemIds) {
      await c.recordReview(itemId: id, rating: FsrsRating.good);
    }
    final word = c.unlockedMiniWords.first;
    await c.recordWordAnswer(word, correct: true);
    expect(c.readWordIds, contains(word.id));
    expect(c.studyPath.stages[2].done, 1);
    expect(c.reviewForecast.dueToday, 0,
        reason: 'word reviews never show up as kana reviews');
  });

  test('the daily goal size persists', () async {
    final c = await launch();
    await c.setBatchesPerDay(2);
    expect((await launch()).dailyGoal.newTarget, 10);
  });
}
