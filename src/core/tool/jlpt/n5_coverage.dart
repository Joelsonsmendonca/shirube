import 'dart:convert';
import 'dart:io';

import 'package:shirube_core/shirube_core.dart';

/// What the Tanos N5 lists hold that the catalog does not teach yet.
class N5Gaps {
  const N5Gaps({
    required this.grammar,
    required this.kanji,
    required this.vocab,
  });

  final List<String> grammar;
  final List<String> kanji;
  final List<String> vocab;
}

const String tanosN5Path = 'tool/jlpt/tanos_n5.json';

String _kana(String entry) =>
    entry.split('|').last.replaceAll(RegExp('[～〜]'), '').trim();

/// A grammar point counts once every lesson it names exists; a word counts
/// when any of its spellings is a study word (story-only glossary entries do
/// not), compared by kana since study words are written in kana.
N5Gaps n5Gaps(StudyContent content, {String path = tanosN5Path}) {
  final ref = jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
  final lessonIds = content.lessons.map((l) => l.id).toSet();
  final kanji = content.kanji.map((k) => k.symbol).toSet();
  final words = content.words.map((w) => w.text).toSet();
  return N5Gaps(
    grammar: <String>[
      for (final g in (ref['grammar']! as List).cast<Map<String, Object?>>())
        if ((g['lessons']! as List).isEmpty ||
            !(g['lessons']! as List).every(lessonIds.contains))
          g['name']! as String,
    ],
    kanji: <String>[
      for (final k in (ref['kanji']! as List).cast<String>())
        if (!kanji.contains(k)) k,
    ],
    vocab: <String>[
      for (final e in (ref['vocab']! as List).cast<List<Object?>>())
        if (!e.cast<String>().map(_kana).any(words.contains))
          e.first! as String,
    ],
  );
}
