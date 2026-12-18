import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/audio_clips.dart';
import 'support/test_content.dart';

void main() {
  test('each folktale bundles two distinct accessible WebP scenes', () async {
    final paths = <String>{};
    for (final story
        in testContent().readings.where((r) => r.readingLevel == 2)) {
      expect(story.scenes, hasLength(2));
      var size = 0;
      for (final scene in story.scenes) {
        final path = scene.image!;
        expect(paths.add(path), isTrue);
        expect(scene.alt?.keys, unorderedEquals(['en', 'pt-BR', 'es']));
        final bytes = await File(path).readAsBytes();
        size += bytes.length;
        expect(String.fromCharCodes(bytes, 8, 12), 'WEBP');
        final codec = await ui.instantiateImageCodec(bytes);
        final frame = await codec.getNextFrame();
        expect(frame.image.width, lessThanOrEqualTo(1080));
        frame.image.dispose();
        codec.dispose();
      }
      expect(size, lessThanOrEqualTo(400000), reason: story.id);
    }
  });

  test('story vocabulary ships with offline pronunciation', () {
    final content = testContent();
    for (final word in content.readingVocab.values.where((w) => w.isSaveable)) {
      final slug = word.audio ?? word.id.split(':').last;
      expect(hasClip('word_$slug'), isTrue, reason: word.id);
    }
    final stories = content.readings.where((r) => r.readingLevel == 2);
    expect(stories, hasLength(8));
    for (final story in stories) {
      expect(story.beforeReading.length, inInclusiveRange(4, 5));
      expect(story.notes.length, inInclusiveRange(2, 4));
      final ids = story.examples.expand((e) => e.tokens).map((t) => t.wordId);
      expect(ids, containsAll(story.beforeReading), reason: story.id);
    }
  });

  test('every sentence a lesson plays ships as an offline audio file', () {
    final content = testContent();
    final ids = <String>{
      for (final lesson in <GrammarLesson>[
        ...content.lessons,
        ...content.writingLessons,
        ...content.readings,
      ]) ...<String>[
        for (final e in lesson.examples) e.audio,
        for (final e in lesson.exercises)
          if (switch (e) {
            ChooseExercise() => e.audio,
            MeaningExercise() => e.audio,
            BuildExercise() => null,
          }
              case final String audio)
            audio,
      ],
      for (final word in content.words)
        if (word.example case final example?) example.audio,
      for (final example in content.readingDictionary.examples) example.audio,
    };
    final missing = <String>[
      for (final id in ids)
        if (!hasClip('sentence_$id')) id,
    ];
    expect(missing, isEmpty);

    final missingWordClips = <String>[
      for (final clip in content.readingDictionary.clips.values.toSet())
        if (!hasClip('word_$clip')) clip,
    ];
    expect(missingWordClips, isEmpty);
  });

  test('the audio library holds exactly the clips the manifest names', () {
    final named = bundledAudio.clips.values.map((p) => p.split('/').last);
    final files = Directory('assets/audio/library')
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last);
    expect(files.toSet(), named.toSet());
    final loose = Directory('assets/audio')
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last);
    expect(loose, <String>['manifest.json']);
  });
}
