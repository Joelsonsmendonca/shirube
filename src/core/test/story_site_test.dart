import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import '../tool/build_story_site.dart';
import '../tool/story_site/story_site.dart';
import 'support/content.dart';

Uint8List? _diskAsset(String path) {
  final file = File(path);
  return file.existsSync() ? file.readAsBytesSync() : null;
}

final AudioManifest _audio = AudioManifest.fromJson(
  jsonDecode(File('../app/assets/audio/manifest.json').readAsStringSync())
      as Map<String, Object?>,
);

StorySiteBuild _build({AssetReader readAsset = _diskAsset}) => StorySite(
      content: loadTestContent(),
      i18n: LocaleRegistry.withBuiltInLocales(),
      readAsset: readAsset,
    ).build();

void main() {
  group('renderToken', () {
    test('puts ruby on the kanji and escapes every data value', () {
      const token = GrammarToken(
        surface: '大きい',
        kana: 'おおきい',
        reading: 'ookii',
        ruby: <RubySegment>[
          RubySegment(text: '大', ruby: 'おお'),
          RubySegment(text: 'きい'),
        ],
        gloss: <String, String>{'en': 'big <b>"&\'</b>'},
        trailingPunctuation: '。',
      );

      final html = renderToken(token, 'en', '../a&b.mp3');

      expect(html, contains('<ruby>大<rp>(</rp><rt>おお</rt><rp>)</rp></ruby>きい'));
      expect(html, contains('data-read="おおきい · ookii"'));
      expect(html,
          contains('data-mean="big &lt;b&gt;&quot;&amp;&#39;&lt;/b&gt;"'));
      expect(html, contains('data-audio="../a&amp;b.mp3"'));
      expect(html, endsWith('</button>。'));
    });

    test('leaves out the audio attribute when the word has no clip', () {
      const token = GrammarToken(
        surface: 'が',
        kana: 'が',
        reading: 'ga',
        gloss: <String, String>{'en': 'subject'},
        isParticle: true,
      );

      expect(renderToken(token, 'en', null), isNot(contains('data-audio')));
    });
  });

  group('webpSize', () {
    test('reads the size of a lossy story illustration', () {
      final bytes = File('../app/assets/images/stories/momotaro_1.webp')
          .readAsBytesSync();

      expect(webpSize(bytes), (1080, 608));
    });

    test('returns null for bytes that are not WebP', () {
      expect(webpSize(Uint8List.fromList(List<int>.filled(40, 0))), isNull);
    });
  });

  group('StorySite.build', () {
    final build = _build();
    final content = loadTestContent();

    test('renders every sample story in the three built-in locales', () {
      expect(sampleStoryIds, hasLength(inInclusiveRange(2, 3)));
      for (final id in sampleStoryIds) {
        final story = content.readings.singleWhere((r) => r.id == id);
        for (final locale in siteLocales) {
          final page = build.files[StorySite.pagePath(story, locale)];
          expect(page, isNotNull, reason: '$id ${locale.tag}');
          expect(page, contains('<html lang="${locale.tag}"'));
          expect(page, contains(esc(story.titleFor(locale.tag))));
          expect(
            page,
            contains('<link rel="canonical" href="$siteBaseUrl'
                '${StorySite.storyDir(story, locale)}">'),
          );
          for (final other in siteLocales) {
            expect(page, contains('hreflang="${other.tag}"'));
          }
          expect(page, contains('hreflang="x-default"'));
        }
      }
    });

    test('keeps text, furigana, translation and alt text in the markup', () {
      for (final id in sampleStoryIds) {
        final story = content.readings.singleWhere((r) => r.id == id);
        for (final locale in siteLocales) {
          final page = build.files[StorySite.pagePath(story, locale)]!;
          for (final scene in story.scenes) {
            if (scene.alt != null) {
              expect(page, contains('alt="${esc(scene.alt![locale.tag]!)}"'));
            }
            for (final line in scene.lines) {
              expect(
                page,
                contains('<p class="tr">'
                    '${esc(line.translationFor(locale.tag))}</p>'),
              );
              for (final segment in line.tokens.expand((t) => t.ruby)) {
                if (segment.ruby == null) continue;
                expect(page, contains('<rt>${segment.ruby}</rt>'));
              }
            }
          }
        }
      }
    });

    test('offers a listen button and copies the clip for every line', () {
      for (final id in sampleStoryIds) {
        final story = content.readings.singleWhere((r) => r.id == id);
        final page = build.files[StorySite.pagePath(story, siteLocales.first)]!;
        for (final line in story.scenes.expand((s) => s.lines)) {
          final path = _audio.pathFor('sentence_${line.audio}')!;
          final target = 'stories/assets/audio/${path.split('/').last}';
          expect(page, contains('data-audio="../../$target"'));
          expect(build.copies[target], '../app/assets/audio/$path');
        }
      }
    });

    test('drops the listen button and the art when the asset is missing', () {
      final bare = _build(
        readAsset: (path) => path.endsWith('.m4a') || path.endsWith('.webp')
            ? null
            : _diskAsset(path),
      );

      for (final page in bare.files.entries
          .where((e) => e.key.endsWith('.html'))
          .map((e) => e.value)) {
        expect(page, isNot(contains('class="play"')));
        expect(page, isNot(contains('<figure>')));
        expect(page, contains('<p class="tr">'));
      }
      expect(bare.copies.keys.where((k) => k.endsWith('.m4a')), isEmpty);
      expect(bare.copies.keys.where((k) => k.endsWith('.webp')), isEmpty);
    });

    test('rejects a sample story id that is not in the catalog', () {
      final shrunk = StudyContent(
        words: content.words,
        lessons: content.lessons,
        readings: content.readings
            .where((r) => r.id != sampleStoryIds.first)
            .toList(),
        readingVocab: content.readingVocab,
      );

      expect(
        () => StorySite(
          content: shrunk,
          i18n: LocaleRegistry.withBuiltInLocales(),
          readAsset: _diskAsset,
        ).build(),
        throwsA(isA<DomainError>()
            .having((e) => e.code, 'code', 'CATALOG_INVALID_FIELD')),
      );
    });
  });

  test('committed docs/site/stories matches the generator output', () {
    final build = buildStorySite();
    final root = Directory('$siteDir/stories');
    expect(root.existsSync(), isTrue,
        reason: 'Run: dart run tool/build_story_site.dart');

    final expected = <String>{...build.files.keys, ...build.copies.keys};
    final actual = root
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.path.substring(siteDir.length + 1))
        .toSet();
    expect(actual, expected,
        reason: 'Stale story site. Run: dart run tool/build_story_site.dart');

    for (final entry in build.files.entries) {
      expect(File('$siteDir/${entry.key}').readAsStringSync(), entry.value,
          reason: '${entry.key} is stale. '
              'Run: dart run tool/build_story_site.dart');
    }
    for (final entry in build.copies.entries) {
      expect(File('$siteDir/${entry.key}').readAsBytesSync(),
          File(entry.value).readAsBytesSync(),
          reason: '${entry.key} differs from ${entry.value}');
    }
  });
}
