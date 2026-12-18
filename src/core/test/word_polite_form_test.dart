import 'dart:convert';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import 'support/content.dart';

Map<String, String> _loc(String en) =>
    <String, String>{'en': en, 'pt-BR': en, 'es': en};

String _words(String? politeForm) => jsonEncode(<String, Object?>{
      'schemaVersion': 1,
      'words': <Object?>[
        <String, Object?>{
          'id': 'ja:word:taberu',
          'language': 'ja',
          'script': 'hiragana',
          'text': 'たべる',
          'reading': 'taberu',
          'translations': _loc('to eat'),
          if (politeForm != null) 'politeForm': politeForm,
        },
      ],
    });

void main() {
  test('a verb can carry its polite form, and other words have none', () {
    final verb = StudyContentCodec.parseWords(_words('たべます')).single;
    expect(verb.politeForm, 'たべます');

    final plain = StudyContentCodec.parseWords(_words(null)).single;
    expect(plain.politeForm, isNull);
  });

  test('a polite form that is not a ます form is rejected', () {
    expect(() => StudyContentCodec.parseWords(_words('たべる')),
        throwsA(isA<DomainError>()));
  });

  test('every shipped polite form is the verb used in its example sentence',
      () {
    final verbs = loadTestContent().words.where((w) => w.politeForm != null);
    expect(verbs, hasLength(93));
    for (final verb in verbs) {
      expect(verb.politeForm, endsWith('ます'), reason: verb.id);
      expect(verb.example?.sentence, contains(verb.politeForm),
          reason: verb.id);
    }
  });
}
