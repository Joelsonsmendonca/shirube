import 'package:shirube_core/shirube_core.dart';

import 'learner_db.dart';

/// What each tool returns. Items are named by symbol and reading only:
/// nothing here identifies the person or the device.
class ProgressReport {
  ProgressReport({
    required LearnerSnapshot snapshot,
    required StudyContent content,
    required CivilDate today,
  }) : locale = snapshot.uiLocale,
       _progress = LearnerProgress.fromReviews(
         catalog: content.extendCatalog(JapaneseKanaCatalog.build()),
         content: content,
         completedBatchIds: snapshot.completedBatchIds,
         reviews: snapshot.reviews,
         savedWords: snapshot.savedWords,
         today: today,
         batchesPerDay: snapshot.batchesPerDay,
         writingOnly: snapshot.writingOnly,
       );

  final String locale;
  final LearnerProgress _progress;

  Map<String, Object?> _item(StudyItem item) => <String, Object?>{
    'symbol': item.symbol,
    'reading': item.reading,
    'script': item.script,
    'meaning': ?item.meaningFor(locale),
  };

  Map<String, Object?> studyPath() {
    final path = _progress.studyPath;
    return <String, Object?>{
      'currentStage': path.current.kind.name,
      'stages': <Object?>[
        for (final stage in path.stages)
          <String, Object?>{
            'stage': stage.kind.name,
            'done': stage.done,
            'total': stage.total,
            'available': stage.available,
            'completed': stage.completed,
          },
      ],
    };
  }

  Map<String, Object?> kana() {
    final byId = <String, StudyItem>{
      for (final item in _progress.catalog.items) item.id: item,
    };
    return <String, Object?>{
      'learned': _progress.learnedItems.map(_item).toList(),
      'weakest': <Object?>[
        for (final id in _progress.weakItemIds)
          if (byId[id] case final item?)
            <String, Object?>{
              ..._item(item),
              'lapses': _progress.cards[id]?.lapses ?? 0,
            },
      ],
    };
  }

  Map<String, Object?> reviewsToday() => <String, Object?>{
    'today': _progress.today.toIsoDate(),
    'reviewedToday': _progress.reviewsToday,
    'dueNow': _progress.reviewPlan.dueCount,
    'streakDays': _progress.streak.currentDays,
  };

  Map<String, Object?> unlockedContent() => <String, Object?>{
    'words': <Object?>[
      for (final word in _progress.unlockedWords)
        <String, Object?>{
          'text': word.text,
          'reading': word.reading,
          'meaning': word.translationFor(locale),
        },
    ],
    'grammarLessons': <Object?>[
      for (final status in _progress.grammarStatuses)
        <String, Object?>{
          'title': status.lesson.titleFor(locale),
          'level': status.lesson.level,
          'unlocked': status.unlocked,
          'completed': status.completed,
          'missingKana': status.missingKana,
        },
    ],
  };

  Map<String, Object?> readingSuggestions() {
    final remaining = [
      for (final status in _progress.readingStatuses)
        if (!status.completed) status.lesson.titleFor(locale),
    ];
    return {
      'next':
          _progress.suggestedReading?.titleFor(locale) ?? remaining.firstOrNull,
      'remaining': remaining,
      'savedWords': [
        for (final word in _progress.savedVocabulary)
          {
            'text': word.text,
            'reading': word.kana ?? word.reading,
            'meaning': word.translationFor(locale),
          },
      ],
    };
  }

  Map<String, Object?> dailyGoal() {
    final goal = _progress.dailyGoal;
    return <String, Object?>{
      'dueReviews': goal.dueToday,
      'newLearnedToday': goal.newLearnedToday,
      'newTarget': goal.newTarget,
      'reviewsCleared': goal.reviewsCleared,
      'met': goal.met,
    };
  }
}
