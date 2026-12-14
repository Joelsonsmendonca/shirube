import 'dart:convert';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

final _day = CivilDate(2026, 12, 5);

WordEntry _word(
  String slug, {
  String? text,
  String? kana,
  WordExample? example,
}) =>
    WordEntry(
      id: 'ja:word:$slug',
      language: 'ja',
      script: 'hiragana',
      text: text ?? slug,
      reading: slug,
      kana: kana,
      translations: <String, String>{'en': slug, 'pt-BR': slug, 'es': slug},
      example: example,
    );

SavedWordEntry _saved(
  String slug, {
  CivilDate? day,
  DateTime? updatedAt,
  bool removed = false,
  String? sourceReadingId,
}) =>
    SavedWordEntry(
      wordId: 'ja:word:$slug',
      savedLocalDate: day ?? _day,
      updatedAtUtc: updatedAt ?? DateTime.utc(2026, 12, 5, 10),
      removed: removed,
      sourceReadingId: sourceReadingId,
    );

ReviewEvent _review(
  String itemId,
  CivilDate on, {
  FsrsRating rating = FsrsRating.good,
  int minute = 0,
}) =>
    ReviewEvent.create(
      itemId: itemId,
      rating: rating,
      localDate: on,
      recordedAtUtc: DateTime.utc(on.year, on.month, on.day, 12, minute),
      deviceId: 'test',
    );

void main() {
  group('SavedWordsMerger', () {
    test('deduplicates same word saved offline on two devices', () {
      final phone = <SavedWordEntry>[
        _saved('yama', updatedAt: DateTime.utc(2026, 12, 5, 9, 0)),
      ];
      final pc = <SavedWordEntry>[
        _saved('yama', updatedAt: DateTime.utc(2026, 12, 5, 9, 5)),
      ];
      final merged = SavedWordsMerger.merge(phone, pc);
      expect(merged, hasLength(1));
      expect(merged.single.wordId, 'ja:word:yama');
      expect(merged.single.removed, isFalse);
    });

    test('newer remove wins over older save and newer re-save restores it', () {
      final save = _saved('yama', updatedAt: DateTime.utc(2026, 12, 5, 9, 0));
      final remove = _saved(
        'yama',
        updatedAt: DateTime.utc(2026, 12, 5, 10, 0),
        removed: true,
      );
      final resave = _saved(
        'yama',
        updatedAt: DateTime.utc(2026, 12, 5, 11, 0),
        removed: false,
      );

      final afterRemove = SavedWordsMerger.merge(
          <SavedWordEntry>[save], <SavedWordEntry>[remove]);
      expect(afterRemove.single.removed, isTrue);

      final reverseRemove = SavedWordsMerger.merge(
          <SavedWordEntry>[remove], <SavedWordEntry>[save]);
      expect(reverseRemove.single.removed, isTrue);

      final afterResave = SavedWordsMerger.merge(
        afterRemove,
        <SavedWordEntry>[resave],
      );
      expect(afterResave.single.removed, isFalse);
    });

    test('tie-breaks deterministically so merge(a, b) == merge(b, a)', () {
      final ts = DateTime.utc(2026, 12, 5, 10, 0);
      final a = _saved('yama', updatedAt: ts, removed: false);
      final b = _saved('yama', updatedAt: ts, removed: true);
      final ab =
          SavedWordsMerger.merge(<SavedWordEntry>[a], <SavedWordEntry>[b]);
      final ba =
          SavedWordsMerger.merge(<SavedWordEntry>[b], <SavedWordEntry>[a]);
      expect(ab.single.removed, ba.single.removed);
    });
  });

  group('ReviewPlan with saved words', () {
    final kana = JapaneseKanaCatalog.build().items.take(30).toList();
    final words = <WordEntry>[for (var i = 0; i < 25; i++) _word('w$i')];

    test('admits new saved words without prior reviews up to shared 10/day cap',
        () {
      final saved = <SavedWordEntry>[
        for (var i = 0; i < 20; i++)
          _saved(
            'w$i',
            day: _day,
            updatedAt: DateTime.utc(2026, 12, 5, 10, i),
          ),
      ];
      final plan = ReviewPlan.build(
        learnedItems: kana,
        cards: const <String, FsrsCard>{},
        reviews: const <ReviewEvent>[],
        words: words,
        lessons: const <GrammarLesson>[],
        savedWords: saved,
        today: _day,
        writingOnly: false,
      );
      final wordTasks = plan.tasks.whereType<WordTask>().toList();
      expect(wordTasks, hasLength(10));
      expect(wordTasks.map((t) => t.word.id).toList(), <String>[
        for (var i = 0; i < 10; i++) 'ja:word:w$i',
      ]);

      final admitted = ReviewPlan.admittedWordIds(
        words: words,
        cards: const <String, FsrsCard>{},
        reviews: const <ReviewEvent>[],
        savedWords: saved,
        today: _day,
      );
      expect(admitted, hasLength(10));
      expect(admitted.contains('ja:word:w10'), isFalse);
    });

    test('saved words share the 10/day cap with trail words', () {
      final trailReviews = <ReviewEvent>[
        for (var i = 0; i < 6; i++) _review('ja:word:w$i', _day, minute: i),
      ];
      final cards =
          SyncReducer.rebuildCards(trailReviews, engine: FsrsEngine());
      // Make trail cards due today so they compete directly in the queue.
      final dueCards = <String, FsrsCard>{
        for (final e in cards.entries)
          e.key: FsrsCard(
            itemId: e.value.itemId,
            state: e.value.state,
            stability: e.value.stability,
            difficulty: e.value.difficulty,
            reps: e.value.reps,
            lapses: e.value.lapses,
            lastReviewDate: e.value.lastReviewDate,
            dueDate: _day,
          ),
      };
      final saved = <SavedWordEntry>[
        for (var i = 6; i < 14; i++)
          _saved(
            'w$i',
            day: _day,
            updatedAt: DateTime.utc(2026, 12, 5, 13, i),
          ),
      ];
      final plan = ReviewPlan.build(
        learnedItems: kana,
        cards: dueCards,
        reviews: trailReviews,
        words: words,
        lessons: const <GrammarLesson>[],
        savedWords: saved,
        today: _day,
        writingOnly: false,
      );
      final wordTasks = plan.tasks.whereType<WordTask>().toList();
      expect(wordTasks, hasLength(10));
    });

    test('clock rollback keeps future-dated saved words waiting until that day',
        () {
      final saved = <SavedWordEntry>[
        _saved('w0', day: _day.addDays(2)),
      ];
      final planToday = ReviewPlan.build(
        learnedItems: kana,
        cards: const <String, FsrsCard>{},
        reviews: const <ReviewEvent>[],
        words: words,
        lessons: const <GrammarLesson>[],
        savedWords: saved,
        today: _day,
        writingOnly: false,
      );
      expect(planToday.tasks.whereType<WordTask>(), isEmpty);

      final planLater = ReviewPlan.build(
        learnedItems: kana,
        cards: const <String, FsrsCard>{},
        reviews: const <ReviewEvent>[],
        words: words,
        lessons: const <GrammarLesson>[],
        savedWords: saved,
        today: _day.addDays(2),
        writingOnly: false,
      );
      expect(planLater.tasks.whereType<WordTask>(), hasLength(1));
    });

    test('soft-removing hides from review while preserving history on re-save',
        () {
      final history = <ReviewEvent>[
        _review('ja:word:w0', _day.addDays(-4)),
      ];
      final cards = SyncReducer.rebuildCards(history, engine: FsrsEngine());
      final dueCards = <String, FsrsCard>{
        'ja:word:w0': FsrsCard(
          itemId: 'ja:word:w0',
          state: cards['ja:word:w0']!.state,
          stability: cards['ja:word:w0']!.stability,
          difficulty: cards['ja:word:w0']!.difficulty,
          reps: cards['ja:word:w0']!.reps,
          lapses: cards['ja:word:w0']!.lapses,
          lastReviewDate: cards['ja:word:w0']!.lastReviewDate,
          dueDate: _day,
        ),
      };

      final removedPlan = ReviewPlan.build(
        learnedItems: kana,
        cards: dueCards,
        reviews: history,
        words: words,
        lessons: const <GrammarLesson>[],
        savedWords: <SavedWordEntry>[
          _saved('w0', removed: true, updatedAt: DateTime.utc(2026, 12, 5, 11)),
        ],
        today: _day,
        writingOnly: false,
      );
      expect(removedPlan.tasks.whereType<WordTask>(), isEmpty);

      final resavedPlan = ReviewPlan.build(
        learnedItems: kana,
        cards: dueCards,
        reviews: history,
        words: words,
        lessons: const <GrammarLesson>[],
        savedWords: <SavedWordEntry>[
          _saved('w0',
              removed: false, updatedAt: DateTime.utc(2026, 12, 5, 12)),
        ],
        today: _day,
        writingOnly: false,
      );
      final task = resavedPlan.tasks.whereType<WordTask>().single;
      expect(task.word.id, 'ja:word:w0');
      expect(task.card.reps, 1);
    });
  });

  group('Backup v3 and LocalSync v2 with savedWords', () {
    test('BackupCodec v3 round-trips savedWords and accepts v2 backups', () {
      expect(ShirubeBackup.currentSchemaVersion, 3);
      final backup = ShirubeBackup(
        schemaVersion: ShirubeBackup.currentSchemaVersion,
        exportedAtUtc: DateTime.utc(2026, 12, 5, 10),
        uiLocale: 'en',
        unlockedBatchIds: const <String>['ja:hiragana:row_a'],
        completedBatchIds: const <String>[],
        masteredScripts: const <String>[],
        customMnemonics: const <String, Map<String, String>>{},
        reviews: const <ReviewEvent>[],
        savedWords: <SavedWordEntry>[
          _saved('yama', sourceReadingId: 'ja:reading:a_nice_day'),
          _saved('kawa', removed: true),
        ],
      );
      final decoded = BackupCodec.decode(BackupCodec.encode(backup));
      expect(decoded.schemaVersion, 3);
      expect(decoded.savedWords, hasLength(2));
      expect(decoded.savedWords.first.sourceReadingId, 'ja:reading:a_nice_day');
      expect(decoded.savedWords.last.removed, isTrue);

      final v2Json = jsonEncode(<String, Object?>{
        'schemaVersion': 2,
        'exportedAtUtc': '2026-12-05T10:00:00.000Z',
        'uiLocale': 'en',
        'unlockedBatchIds': <String>['ja:hiragana:row_a'],
        'completedBatchIds': <String>[],
        'masteredScripts': <String>[],
        'customMnemonics': <String, Object?>{},
        'reviews': <Object?>[],
      });
      final v2 = BackupCodec.decode(v2Json);
      expect(v2.schemaVersion, 2);
      expect(v2.savedWords, isEmpty);

      // Rejects unknown fields in savedWords and unknown word IDs when checked.
      final badField = jsonEncode(<String, Object?>{
        'schemaVersion': 3,
        'exportedAtUtc': '2026-12-05T10:00:00.000Z',
        'uiLocale': 'en',
        'unlockedBatchIds': <String>[],
        'customMnemonics': <String, Object?>{},
        'reviews': <Object?>[],
        'savedWords': <Object?>[
          <String, Object?>{
            'wordId': 'ja:word:yama',
            'savedLocalDate': '2026-12-05',
            'updatedAtUtc': '2026-12-05T10:00:00.000Z',
            'removed': false,
            'bogus': 1,
          },
        ],
      });
      expect(
        () => BackupCodec.decode(badField),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'BACKUP_UNKNOWN_FIELD')),
      );
      expect(
        () => BackupCodec.validateKnownSavedWords(
          decoded,
          const <String>{'ja:word:yama'},
        ),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'BACKUP_INVALID_FIELD')),
      );
    });

    test('LocalSyncPayload v2 merges savedWords and accepts v1 payloads', () {
      expect(LocalSyncPayload.currentProtocolVersion, 2);
      final local = LocalSyncPayload(
        protocolVersion: LocalSyncPayload.currentProtocolVersion,
        deviceId: 'phone',
        sentAtUtc: DateTime.utc(2026, 12, 5, 10),
        unlockedBatchIds: const <String>[],
        completedBatchIds: const <String>[],
        reviews: const <ReviewEvent>[],
        customMnemonics: const <CustomMnemonicEntry>[],
        savedWords: <SavedWordEntry>[
          _saved('yama', updatedAt: DateTime.utc(2026, 12, 5, 9)),
        ],
      );
      final remote = LocalSyncPayload(
        protocolVersion: LocalSyncPayload.currentProtocolVersion,
        deviceId: 'pc',
        sentAtUtc: DateTime.utc(2026, 12, 5, 11),
        unlockedBatchIds: const <String>[],
        completedBatchIds: const <String>[],
        reviews: const <ReviewEvent>[],
        customMnemonics: const <CustomMnemonicEntry>[],
        savedWords: <SavedWordEntry>[
          _saved('yama',
              updatedAt: DateTime.utc(2026, 12, 5, 10), removed: true),
          _saved('kawa', updatedAt: DateTime.utc(2026, 12, 5, 10)),
        ],
      );

      final merged = LocalSyncEngine.merge(local, remote);
      final roundTrip = LocalSyncPayload.decodeJson(merged.encodeJson());
      expect(roundTrip.savedWords, hasLength(2));
      expect(
        roundTrip.savedWords
            .firstWhere((e) => e.wordId == 'ja:word:yama')
            .removed,
        isTrue,
      );
      expect(
        roundTrip.savedWords
            .firstWhere((e) => e.wordId == 'ja:word:kawa')
            .removed,
        isFalse,
      );

      final v1Json = jsonEncode(<String, Object?>{
        'protocolVersion': 1,
        'deviceId': 'old-phone',
        'sentAtUtc': '2026-12-05T10:00:00.000Z',
        'unlockedBatchIds': <String>[],
        'completedBatchIds': <String>[],
        'reviews': <Object?>[],
        'customMnemonics': <Object?>[],
      });
      final v1 = LocalSyncPayload.decodeJson(v1Json);
      expect(v1.protocolVersion, 1);
      expect(v1.savedWords, isEmpty);
    });
  });

  group('AnkiExportCodec for saved reading words', () {
    test('uses kana reading and includes story context sentence when available',
        () {
      final word = _word(
        'inu',
        text: '犬',
        kana: 'いぬ',
        example: const WordExample(
          sentence: '白い 犬 が います。',
          reading: 'shiroi inu ga imasu',
          translations: <String, String>{
            'en': 'There is a white dog.',
            'pt-BR': 'Há um cachorro branco.',
            'es': 'Hay un perro blanco.',
          },
          audio: 'a_nice_day_4',
        ),
      );
      final notes = AnkiExportCodec.buildNotesForWords(
        words: <WordEntry>[word],
        locale: 'en',
      );
      expect(notes, hasLength(1));
      expect(notes.single.front, '犬');
      expect(notes.single.reading, 'いぬ');
      expect(notes.single.mnemonic, contains('白い 犬 が います。'));
    });
  });
}
