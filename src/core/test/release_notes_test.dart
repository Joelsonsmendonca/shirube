import 'dart:convert';
import 'dart:io';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

String _json(Map<String, Object?> m) => jsonEncode(m);

Matcher _domainError(String code) =>
    throwsA(isA<DomainError>().having((e) => e.code, 'code', code));

final _valid = <String, Object?>{
  'version': '0.2.0',
  'notes': <String, Object?>{
    'pt-BR': <String>['Revisão sempre visível na tela inicial.'],
    'en': <String>['Review always visible on the home screen.'],
    'es': <String>['Repaso siempre visible en la pantalla de inicio.'],
  },
};

void main() {
  group('ReleaseNotes.parseJson', () {
    test('picks the user locale, then its language, then English', () {
      final notes =
          ReleaseNotes.parseJson(_json(_valid), expectedVersion: '0.2.0');
      expect(notes.linesFor('pt-BR'),
          <String>['Revisão sempre visível na tela inicial.']);
      expect(notes.linesFor('es-MX'),
          <String>['Repaso siempre visible en la pantalla de inicio.']);
      expect(notes.linesFor('ko-KR'),
          <String>['Review always visible on the home screen.']);
    });

    test('rejects malformed JSON', () {
      expect(() => ReleaseNotes.parseJson('{nope', expectedVersion: '0.2.0'),
          _domainError('RELEASE_NOTES_INVALID_JSON'));
    });

    test('rejects unknown fields', () {
      expect(
          () => ReleaseNotes.parseJson(
              _json(<String, Object?>{..._valid, 'html': '<script>'}),
              expectedVersion: '0.2.0'),
          _domainError('RELEASE_NOTES_UNKNOWN_FIELD'));
    });

    test('rejects notes published for another version', () {
      expect(
          () => ReleaseNotes.parseJson(_json(_valid), expectedVersion: '0.3.0'),
          _domainError('RELEASE_NOTES_INVALID_FIELD'));
    });

    test('requires English as the last fallback', () {
      final noEnglish = <String, Object?>{
        'version': '0.2.0',
        'notes': <String, Object?>{
          'pt-BR': <String>['Só em português.'],
        },
      };
      expect(
          () => ReleaseNotes.parseJson(_json(noEnglish),
              expectedVersion: '0.2.0'),
          _domainError('RELEASE_NOTES_INVALID_FIELD'));
    });

    test('rejects empty, non-text or oversized lines', () {
      for (final lines in <Object?>[
        <String>[],
        <Object?>[42],
        <String>['   '],
        <String>['x' * 301],
        List<String>.filled(21, 'line'),
      ]) {
        final bad = <String, Object?>{
          'version': '0.2.0',
          'notes': <String, Object?>{'en': lines},
        };
        expect(
            () => ReleaseNotes.parseJson(_json(bad), expectedVersion: '0.2.0'),
            _domainError('RELEASE_NOTES_INVALID_FIELD'),
            reason: '$lines');
      }
    });
  });

  test('every release notes file in docs/release-notes is valid', () {
    final dir = Directory('../../docs/release-notes');
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();
    expect(files, isNotEmpty);
    for (final file in files) {
      final name = file.uri.pathSegments.last;
      final version = name.substring(0, name.length - '.json'.length);
      final notes = ReleaseNotes.parseJson(file.readAsStringSync(),
          expectedVersion: version);
      for (final locale in <String>['pt-BR', 'en', 'es']) {
        expect(notes.hasExactLocale(locale), isTrue,
            reason: '$name is missing $locale');
      }
    }
  });
}
