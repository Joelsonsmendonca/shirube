import 'models.dart';

/// Language-agnostic dynamic filter: unlocks words composed 100% of already known characters.
class MiniWordUnlocker {
  static List<WordEntry> unlockableWords({
    required Iterable<WordEntry> words,
    required Set<String> knownSymbols,
  }) {
    if (knownSymbols.isEmpty) {
      return const <WordEntry>[];
    }

    final unlocked = <WordEntry>[];
    for (final word in words) {
      if (isWordUnlocked(word.text, knownSymbols)) {
        unlocked.add(word);
      }
    }
    return List<WordEntry>.unmodifiable(unlocked);
  }

  static bool isWordUnlocked(String text, Set<String> knownSymbols) {
    final glyphs = text.runes.map(String.fromCharCode).toList();
    if (glyphs.isEmpty) {
      return false;
    }
    for (final glyph in glyphs) {
      if (!knownSymbols.contains(glyph)) {
        return false;
      }
    }
    return true;
  }
}

/// Real Japanese words unlocked progressively starting from the very first vowel batch.
class JapaneseMiniWords {
  static const List<WordEntry> entries = <WordEntry>[
    // Unlocked immediately after row_a (あいうえお)
    WordEntry(
      id: 'ja:word:ai',
      language: 'ja',
      script: 'hiragana',
      text: 'あい',
      reading: 'ai',
      translations: <String, String>{
        'en': 'love',
        'pt-BR': 'amor',
        'es': 'amor'
      },
    ),
    WordEntry(
      id: 'ja:word:ue',
      language: 'ja',
      script: 'hiragana',
      text: 'うえ',
      reading: 'ue',
      translations: <String, String>{
        'en': 'up / above',
        'pt-BR': 'cima',
        'es': 'arriba'
      },
    ),
    WordEntry(
      id: 'ja:word:ao',
      language: 'ja',
      script: 'hiragana',
      text: 'あお',
      reading: 'ao',
      translations: <String, String>{
        'en': 'blue',
        'pt-BR': 'azul',
        'es': 'azul'
      },
    ),
    WordEntry(
      id: 'ja:word:ie',
      language: 'ja',
      script: 'hiragana',
      text: 'いえ',
      reading: 'ie',
      translations: <String, String>{
        'en': 'house',
        'pt-BR': 'casa',
        'es': 'casa'
      },
    ),
    // Unlocked with row_ka
    WordEntry(
      id: 'ja:word:aka',
      language: 'ja',
      script: 'hiragana',
      text: 'あか',
      reading: 'aka',
      translations: <String, String>{
        'en': 'red',
        'pt-BR': 'vermelho',
        'es': 'rojo'
      },
    ),
    WordEntry(
      id: 'ja:word:ike',
      language: 'ja',
      script: 'hiragana',
      text: 'いけ',
      reading: 'ike',
      translations: <String, String>{
        'en': 'pond',
        'pt-BR': 'lago',
        'es': 'estanque'
      },
    ),
    WordEntry(
      id: 'ja:word:eki',
      language: 'ja',
      script: 'hiragana',
      text: 'えき',
      reading: 'eki',
      translations: <String, String>{
        'en': 'station',
        'pt-BR': 'estação',
        'es': 'estación'
      },
    ),
    WordEntry(
      id: 'ja:word:kao',
      language: 'ja',
      script: 'hiragana',
      text: 'かお',
      reading: 'kao',
      translations: <String, String>{
        'en': 'face',
        'pt-BR': 'rosto',
        'es': 'cara'
      },
    ),
    // Unlocked with row_sa
    WordEntry(
      id: 'ja:word:sushi',
      language: 'ja',
      script: 'hiragana',
      text: 'すし',
      reading: 'sushi',
      translations: <String, String>{
        'en': 'sushi',
        'pt-BR': 'sushi',
        'es': 'sushi'
      },
    ),
    WordEntry(
      id: 'ja:word:ushi',
      language: 'ja',
      script: 'hiragana',
      text: 'うし',
      reading: 'ushi',
      translations: <String, String>{
        'en': 'cow',
        'pt-BR': 'vaca',
        'es': 'vaca'
      },
    ),
    WordEntry(
      id: 'ja:word:asa',
      language: 'ja',
      script: 'hiragana',
      text: 'あさ',
      reading: 'asa',
      translations: <String, String>{
        'en': 'morning',
        'pt-BR': 'manhã',
        'es': 'mañana'
      },
    ),
    WordEntry(
      id: 'ja:word:kasa',
      language: 'ja',
      script: 'hiragana',
      text: 'かさ',
      reading: 'kasa',
      translations: <String, String>{
        'en': 'umbrella',
        'pt-BR': 'guarda-chuva',
        'es': 'paraguas'
      },
    ),
    // Unlocked with row_ta / row_na
    WordEntry(
      id: 'ja:word:tako',
      language: 'ja',
      script: 'hiragana',
      text: 'たこ',
      reading: 'tako',
      translations: <String, String>{
        'en': 'octopus',
        'pt-BR': 'polvo',
        'es': 'pulpo'
      },
    ),
    WordEntry(
      id: 'ja:word:tsuki',
      language: 'ja',
      script: 'hiragana',
      text: 'つき',
      reading: 'tsuki',
      translations: <String, String>{
        'en': 'moon',
        'pt-BR': 'lua',
        'es': 'luna'
      },
    ),
    WordEntry(
      id: 'ja:word:neko',
      language: 'ja',
      script: 'hiragana',
      text: 'ねこ',
      reading: 'neko',
      translations: <String, String>{
        'en': 'cat',
        'pt-BR': 'gato',
        'es': 'gato'
      },
    ),
    WordEntry(
      id: 'ja:word:inu',
      language: 'ja',
      script: 'hiragana',
      text: 'いぬ',
      reading: 'inu',
      translations: <String, String>{
        'en': 'dog',
        'pt-BR': 'cachorro',
        'es': 'perro'
      },
    ),
    // Unlocked with row_ha / row_ma / row_ya / row_ra / row_wa
    WordEntry(
      id: 'ja:word:hana',
      language: 'ja',
      script: 'hiragana',
      text: 'はな',
      reading: 'hana',
      translations: <String, String>{
        'en': 'flower',
        'pt-BR': 'flor',
        'es': 'flor'
      },
    ),
    WordEntry(
      id: 'ja:word:hoshi',
      language: 'ja',
      script: 'hiragana',
      text: 'ほし',
      reading: 'hoshi',
      translations: <String, String>{
        'en': 'star',
        'pt-BR': 'estrela',
        'es': 'estrella'
      },
    ),
    WordEntry(
      id: 'ja:word:yama',
      language: 'ja',
      script: 'hiragana',
      text: 'やま',
      reading: 'yama',
      translations: <String, String>{
        'en': 'mountain',
        'pt-BR': 'montanha',
        'es': 'montaña'
      },
    ),
    WordEntry(
      id: 'ja:word:yuki',
      language: 'ja',
      script: 'hiragana',
      text: 'ゆき',
      reading: 'yuki',
      translations: <String, String>{
        'en': 'snow',
        'pt-BR': 'neve',
        'es': 'nieve'
      },
    ),
    WordEntry(
      id: 'ja:word:sora',
      language: 'ja',
      script: 'hiragana',
      text: 'そら',
      reading: 'sora',
      translations: <String, String>{
        'en': 'sky',
        'pt-BR': 'céu',
        'es': 'cielo'
      },
    ),
    WordEntry(
      id: 'ja:word:sakura',
      language: 'ja',
      script: 'hiragana',
      text: 'さくら',
      reading: 'sakura',
      translations: <String, String>{
        'en': 'cherry blossom',
        'pt-BR': 'cerejeira',
        'es': 'flor de cerezo'
      },
    ),
    WordEntry(
      id: 'ja:word:nihon',
      language: 'ja',
      script: 'hiragana',
      text: 'にほん',
      reading: 'nihon',
      translations: <String, String>{
        'en': 'Japan',
        'pt-BR': 'Japão',
        'es': 'Japón'
      },
    ),
    // Katakana real words
    WordEntry(
      id: 'ja:word:aisu',
      language: 'ja',
      script: 'katakana',
      text: 'アイス',
      reading: 'aisu',
      translations: <String, String>{
        'en': 'ice cream',
        'pt-BR': 'sorvete',
        'es': 'helado'
      },
    ),
    WordEntry(
      id: 'ja:word:kamera',
      language: 'ja',
      script: 'katakana',
      text: 'カメラ',
      reading: 'kamera',
      translations: <String, String>{
        'en': 'camera',
        'pt-BR': 'câmera',
        'es': 'cámara'
      },
    ),
    WordEntry(
      id: 'ja:word:anime',
      language: 'ja',
      script: 'katakana',
      text: 'アニメ',
      reading: 'anime',
      translations: <String, String>{
        'en': 'anime',
        'pt-BR': 'anime',
        'es': 'anime'
      },
    ),
  ];
}
