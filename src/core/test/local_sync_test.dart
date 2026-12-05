import 'dart:convert';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

void main() {
  group('PinGuard security for local LAN/USB sync', () {
    test('generates 6-digit numeric PIN and validates with constant-time check',
        () {
      final now = DateTime.utc(2026, 12, 5, 8, 0);
      final guard = PinGuard.create(
        nowUtc: () => now,
        ttl: const Duration(minutes: 5),
        maxAttempts: 5,
      );

      expect(RegExp(r'^\d{6}$').hasMatch(guard.pin), isTrue);
      expect(guard.verify(guard.pin), isTrue);
    });

    test('locks out after 5 failed attempts and expires after 5 minutes', () {
      var now = DateTime.utc(2026, 12, 5, 8, 0);
      final guard = PinGuard.withPin(
        '482910',
        nowUtc: () => now,
        ttl: const Duration(minutes: 5),
        maxAttempts: 5,
      );

      for (var i = 0; i < 4; i++) {
        expect(guard.verify('000000'), isFalse);
      }
      // 5th wrong attempt triggers lockout
      expect(
        () => guard.verify('000000'),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'SYNC_PIN_LOCKED')),
      );
      // Even the correct PIN is rejected once locked
      expect(
        () => guard.verify('482910'),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'SYNC_PIN_LOCKED')),
      );

      // Fresh guard expires after TTL
      final expiring = PinGuard.withPin(
        '123456',
        nowUtc: () => now,
        ttl: const Duration(minutes: 5),
      );
      now = now.add(const Duration(minutes: 6));
      expect(
        () => expiring.verify('123456'),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'SYNC_PIN_EXPIRED')),
      );
    });
  });

  group('LocalSyncPayload strict schema & bidirectional merge', () {
    test(
        'merges reviews, batches, and timestamped custom mnemonics deterministically',
        () {
      final phonePayload = LocalSyncPayload(
        protocolVersion: LocalSyncPayload.currentProtocolVersion,
        deviceId: 'phone-s25',
        sentAtUtc: DateTime.utc(2026, 12, 5, 9, 0),
        unlockedBatchIds: const <String>[
          'ja:hiragana:row_a',
          'ja:hiragana:row_ka'
        ],
        completedBatchIds: const <String>['ja:hiragana:row_a'],
        reviews: <ReviewEvent>[
          ReviewEvent(
            reviewId: '11111111-1111-4111-8111-111111111111',
            itemId: 'ja:hiragana:a',
            rating: FsrsRating.good,
            localDate: CivilDate(2026, 12, 5),
            recordedAtUtc: DateTime.utc(2026, 12, 5, 7, 0),
            deviceId: 'phone-s25',
          ),
        ],
        customMnemonics: <CustomMnemonicEntry>[
          CustomMnemonicEntry(
            itemId: 'ja:hiragana:o',
            locale: 'pt-BR',
            text: 'Taco de golfe batendo na bola O',
            updatedAtUtc: DateTime.utc(2026, 12, 5, 8, 30),
          ),
          CustomMnemonicEntry(
            itemId: 'ja:hiragana:a',
            locale: 'pt-BR',
            text: 'Dica antiga do celular',
            updatedAtUtc: DateTime.utc(2026, 12, 5, 7, 0),
          ),
        ],
      );

      final pcPayload = LocalSyncPayload(
        protocolVersion: LocalSyncPayload.currentProtocolVersion,
        deviceId: 'linux-pc',
        sentAtUtc: DateTime.utc(2026, 12, 5, 9, 5),
        unlockedBatchIds: const <String>[
          'ja:hiragana:row_a',
          'ja:katakana:row_a'
        ],
        completedBatchIds: const <String>['ja:katakana:row_a'],
        reviews: <ReviewEvent>[
          // Duplicate event already on phone
          phonePayload.reviews.first,
          ReviewEvent(
            reviewId: '22222222-2222-4222-8222-222222222222',
            itemId: 'ja:katakana:a',
            rating: FsrsRating.hard,
            localDate: CivilDate(2026, 12, 5),
            recordedAtUtc: DateTime.utc(2026, 12, 5, 8, 0),
            deviceId: 'linux-pc',
          ),
        ],
        customMnemonics: <CustomMnemonicEntry>[
          // Newer edit for hiragana:a wins cleanly without losing phone's edit on hiragana:o
          CustomMnemonicEntry(
            itemId: 'ja:hiragana:a',
            locale: 'pt-BR',
            text: 'Dica nova editada no PC',
            updatedAtUtc: DateTime.utc(2026, 12, 5, 9, 0),
          ),
        ],
      );

      final mergedA = LocalSyncEngine.merge(phonePayload, pcPayload);
      final mergedB = LocalSyncEngine.merge(pcPayload, phonePayload);

      expect(mergedA.reviews.length, equals(2));
      expect(mergedA.reviews.map((r) => r.reviewId),
          equals(mergedB.reviews.map((r) => r.reviewId)));
      expect(
        mergedA.unlockedBatchIds,
        containsAll(<String>[
          'ja:hiragana:row_a',
          'ja:hiragana:row_ka',
          'ja:katakana:row_a'
        ]),
      );
      expect(
        mergedA.completedBatchIds,
        containsAll(<String>['ja:hiragana:row_a', 'ja:katakana:row_a']),
      );

      final byKey = <String, String>{
        for (final m in mergedA.customMnemonics)
          '${m.itemId}|${m.locale}': m.text,
      };
      expect(byKey['ja:hiragana:o|pt-BR'],
          equals('Taco de golfe batendo na bola O'));
      expect(byKey['ja:hiragana:a|pt-BR'], equals('Dica nova editada no PC'));

      // Strict round-trip JSON encode/decode
      final roundTrip = LocalSyncPayload.decodeJson(mergedA.encodeJson());
      expect(roundTrip.reviews.length, equals(2));
      expect(roundTrip.customMnemonics.length, equals(2));
    });

    test(
        'rejects corrupt JSON, unknown fields, and unsupported protocol versions',
        () {
      expect(
        () => LocalSyncPayload.decodeJson('{bad'),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'SYNC_CORRUPT_JSON')),
      );

      final unknownField = jsonEncode(<String, Object?>{
        'protocolVersion': 1,
        'deviceId': 'pc',
        'sentAtUtc': '2026-12-05T09:00:00.000Z',
        'unlockedBatchIds': <String>[],
        'completedBatchIds': <String>[],
        'reviews': <Object?>[],
        'customMnemonics': <Object?>[],
        'evilExtra': true,
      });
      expect(
        () => LocalSyncPayload.decodeJson(unknownField),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'SYNC_UNKNOWN_FIELD')),
      );

      final futureVersion = jsonEncode(<String, Object?>{
        'protocolVersion': 99,
        'deviceId': 'pc',
        'sentAtUtc': '2026-12-05T09:00:00.000Z',
        'unlockedBatchIds': <String>[],
        'completedBatchIds': <String>[],
        'reviews': <Object?>[],
        'customMnemonics': <Object?>[],
      });
      expect(
        () => LocalSyncPayload.decodeJson(futureVersion),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'SYNC_UNSUPPORTED_VERSION')),
      );
    });
  });

  group('Vivid 92 Kana mnemonics quality', () {
    test(
        'every basic Kana has a descriptive visual mnemonic in pt-BR, en, and es',
        () {
      final catalog = JapaneseKanaCatalog.build();
      final basic = catalog.items.where((i) => i.category == 'basic').toList();
      expect(basic.length, equals(92));
      for (final item in basic) {
        expect(item.mnemonicFor('pt-BR').length, greaterThanOrEqualTo(20),
            reason: 'Short pt-BR mnemonic for ${item.symbol}');
        expect(item.mnemonicFor('en').length, greaterThanOrEqualTo(20),
            reason: 'Short en mnemonic for ${item.symbol}');
        expect(item.mnemonicFor('es').length, greaterThanOrEqualTo(20),
            reason: 'Short es mnemonic for ${item.symbol}');
      }
    });
  });
}
