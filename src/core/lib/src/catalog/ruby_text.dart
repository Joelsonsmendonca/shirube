import 'package:meta/meta.dart';

import '../errors/domain_error.dart';
import 'models.dart';

/// How ruby readings above kanji are displayed inside the reader.
enum FuriganaMode {
  all,
  unknownKanji,
  none;

  static FuriganaMode parse(String? raw) => switch (raw) {
        'unknownKanji' => FuriganaMode.unknownKanji,
        'none' => FuriganaMode.none,
        _ => FuriganaMode.all,
      };
}

/// One inline piece of a Japanese token: either plain text (`ruby == null`) or
/// a kanji run annotated with its kana reading.
@immutable
class RubySegment {
  const RubySegment({required this.text, this.ruby});

  final String text;
  final String? ruby;

  @override
  bool operator ==(Object other) =>
      other is RubySegment && other.text == text && other.ruby == ruby;

  @override
  int get hashCode => Object.hash(text, ruby);

  @override
  String toString() => ruby == null ? text : '{$text:$ruby}';
}

@immutable
class ParsedRubyText {
  const ParsedRubyText({
    required this.plain,
    required this.kana,
    required this.segments,
  });

  final String plain;
  final String kana;
  final List<RubySegment> segments;

  bool get hasRuby => segments.any((s) => s.ruby != null);
}

/// Pure Dart parser for `{漢字:かな}` furigana markup and kana mora splitting.
class RubyText {
  static final RegExp _kanaOnly =
      RegExp(r'^[\u3041-\u3096\u30A1-\u30FA\u30FC]+$');
  static const Set<String> _combiningSmallKana = <String>{
    'ゃ',
    'ゅ',
    'ょ',
    'ぁ',
    'ぃ',
    'ぅ',
    'ぇ',
    'ぉ',
    'ャ',
    'ュ',
    'ョ',
    'ァ',
    'ィ',
    'ゥ',
    'ェ',
    'ォ',
  };

  static bool isKanjiRune(int rune) =>
      (rune >= 0x4E00 && rune <= 0x9FFF) ||
      (rune >= 0x3400 && rune <= 0x4DBF) ||
      rune == 0x3005; // 々

  static bool containsKanji(String text) => text.runes.any(isKanjiRune);

  /// Parses `{Kanji:kana}` segments. In [strict] mode, any kanji outside a
  /// `{...:...}` pair throws a [DomainError] so missing ruby fails CI.
  static ParsedRubyText parse(
    String marked, {
    bool strict = true,
    String fieldPath = 'text',
  }) {
    final segments = <RubySegment>[];
    final plainBuf = StringBuffer();
    final kanaBuf = StringBuffer();
    final plainRun = StringBuffer();

    void flushPlain() {
      if (plainRun.isEmpty) return;
      final run = plainRun.toString();
      if (strict && containsKanji(run)) {
        throw DomainError(
            'CATALOG_INVALID_FIELD', <String, Object?>{'field': fieldPath});
      }
      segments.add(RubySegment(text: run));
      plainBuf.write(run);
      kanaBuf.write(run);
      plainRun.clear();
    }

    var i = 0;
    while (i < marked.length) {
      final ch = marked[i];
      if (ch == '}') {
        throw DomainError(
            'CATALOG_INVALID_FIELD', <String, Object?>{'field': fieldPath});
      }
      if (ch == '{') {
        flushPlain();
        final close = marked.indexOf('}', i + 1);
        if (close == -1) {
          throw DomainError(
              'CATALOG_INVALID_FIELD', <String, Object?>{'field': fieldPath});
        }
        final inner = marked.substring(i + 1, close);
        if (inner.contains('{')) {
          throw DomainError(
              'CATALOG_INVALID_FIELD', <String, Object?>{'field': fieldPath});
        }
        final parts = inner.split(':');
        if (parts.length != 2) {
          throw DomainError(
              'CATALOG_INVALID_FIELD', <String, Object?>{'field': fieldPath});
        }
        final base = parts[0];
        final ruby = parts[1];
        if (base.isEmpty || ruby.isEmpty || !_kanaOnly.hasMatch(ruby)) {
          throw DomainError(
              'CATALOG_INVALID_FIELD', <String, Object?>{'field': fieldPath});
        }
        segments.add(RubySegment(text: base, ruby: ruby));
        plainBuf.write(base);
        kanaBuf.write(ruby);
        i = close + 1;
      } else {
        plainRun.write(ch);
        i += 1;
      }
    }
    flushPlain();

    return ParsedRubyText(
      plain: plainBuf.toString(),
      kana: kanaBuf.toString(),
      segments: List<RubySegment>.unmodifiable(segments),
    );
  }

  /// Decides whether [segment]'s ruby should be visible under [mode].
  static bool shouldShowRuby(
    RubySegment segment,
    FuriganaMode mode,
    Set<String> knownKanji,
  ) {
    if (segment.ruby == null) return false;
    return switch (mode) {
      FuriganaMode.all => true,
      FuriganaMode.none => false,
      FuriganaMode.unknownKanji => segment.text.runes
          .where(isKanjiRune)
          .any((r) => !knownKanji.contains(String.fromCharCode(r))),
    };
  }

  /// Splits a kana string into Japanese moras (beats).
  static List<String> splitMoras(String kana) {
    final chars = kana.runes.map(String.fromCharCode).toList();
    final moras = <String>[];
    for (final ch in chars) {
      if (_combiningSmallKana.contains(ch) && moras.isNotEmpty) {
        moras[moras.length - 1] = '${moras.last}$ch';
      } else {
        moras.add(ch);
      }
    }
    return moras;
  }

  /// Returns a mora-separated pronunciation hint for one kana word.
  /// When [romaji] is false, returns kana beats (`き・っ・て`).
  /// When [romaji] is true, returns Hepburn beats (`ki-t-te`), falling back
  /// to plain kana if any mora cannot be mapped cleanly.
  static String moraHint(String kana, {required bool romaji}) {
    final moras = splitMoras(kana);
    if (moras.isEmpty) return kana;
    if (!romaji) return moras.join('・');

    final out = <String>[];
    for (var i = 0; i < moras.length; i++) {
      final m = moras[i];
      if (m == 'っ' || m == 'ッ') {
        if (i + 1 < moras.length) {
          final next = _moraRomaji[moras[i + 1]];
          if (next != null && next.isNotEmpty) {
            out.add(next[0] == 'c' ? 't' : next[0]);
            continue;
          }
        }
        return kana;
      }
      if (m == 'ー') {
        if (out.isNotEmpty) {
          final prev = out.last;
          out.add(prev[prev.length - 1]);
          continue;
        }
        return kana;
      }
      final mapped = _moraRomaji[m];
      if (mapped == null) return kana;
      out.add(mapped);
    }
    return out.join('-');
  }

  /// Builds a sentence-level mora pronunciation line from its tokens.
  static String sentenceMoraHint(
    List<GrammarToken> tokens, {
    required bool romaji,
  }) {
    final parts = <String>[];
    for (final t in tokens) {
      final rawKana = (t.kana ?? t.surface)
          .replaceAll(RegExp(r'[^\u3041-\u3096\u30A1-\u30FA\u30FC]'), '');
      if (rawKana.isEmpty) continue;
      if (romaji && t.isParticle && t.reading != null) {
        parts.add(t.reading!);
      } else {
        parts.add(moraHint(rawKana, romaji: romaji));
      }
    }
    return parts.join('  ');
  }

  static const Map<String, String> _moraRomaji = <String, String>{
    // Hiragana basic
    'あ': 'a', 'い': 'i', 'う': 'u', 'え': 'e', 'お': 'o',
    'か': 'ka', 'き': 'ki', 'く': 'ku', 'け': 'ke', 'こ': 'ko',
    'さ': 'sa', 'し': 'shi', 'す': 'su', 'せ': 'se', 'そ': 'so',
    'た': 'ta', 'ち': 'chi', 'つ': 'tsu', 'て': 'te', 'と': 'to',
    'な': 'na', 'に': 'ni', 'ぬ': 'nu', 'ね': 'ne', 'の': 'no',
    'は': 'ha', 'ひ': 'hi', 'ふ': 'fu', 'へ': 'he', 'ほ': 'ho',
    'ま': 'ma', 'み': 'mi', 'む': 'mu', 'め': 'me', 'も': 'mo',
    'や': 'ya', 'ゆ': 'yu', 'よ': 'yo',
    'ら': 'ra', 'り': 'ri', 'る': 'ru', 'れ': 're', 'ろ': 'ro',
    'わ': 'wa', 'を': 'o', 'ん': 'n',
    // Hiragana dakuten / handakuten
    'が': 'ga', 'ぎ': 'gi', 'ぐ': 'gu', 'げ': 'ge', 'ご': 'go',
    'ざ': 'za', 'じ': 'ji', 'ず': 'zu', 'ぜ': 'ze', 'ぞ': 'zo',
    'だ': 'da', 'ぢ': 'ji', 'づ': 'zu', 'で': 'de', 'ど': 'do',
    'ば': 'ba', 'び': 'bi', 'ぶ': 'bu', 'べ': 'be', 'ぼ': 'bo',
    'ぱ': 'pa', 'ぴ': 'pi', 'ぷ': 'pu', 'ぺ': 'pe', 'ぽ': 'po',
    // Hiragana yoon
    'きゃ': 'kya', 'きゅ': 'kyu', 'きょ': 'kyo',
    'しゃ': 'sha', 'しゅ': 'shu', 'しょ': 'sho',
    'ちゃ': 'cha', 'ちゅ': 'chu', 'ちょ': 'cho',
    'にゃ': 'nya', 'にゅ': 'nyu', 'にょ': 'nyo',
    'ひゃ': 'hya', 'ひゅ': 'hyu', 'ひょ': 'hyo',
    'みゃ': 'mya', 'みゅ': 'myu', 'みょ': 'myo',
    'りゃ': 'rya', 'りゅ': 'ryu', 'りょ': 'ryo',
    'ぎゃ': 'gya', 'ぎゅ': 'gyu', 'ぎょ': 'gyo',
    'じゃ': 'ja', 'じゅ': 'ju', 'じょ': 'jo',
    'びゃ': 'bya', 'びゅ': 'byu', 'びょ': 'byo',
    'ぴゃ': 'pya', 'ぴゅ': 'pyu', 'ぴょ': 'pyo',
    // Katakana basic
    'ア': 'a', 'イ': 'i', 'ウ': 'u', 'エ': 'e', 'オ': 'o',
    'カ': 'ka', 'キ': 'ki', 'ク': 'ku', 'ケ': 'ke', 'コ': 'ko',
    'サ': 'sa', 'シ': 'shi', 'ス': 'su', 'セ': 'se', 'ソ': 'so',
    'タ': 'ta', 'チ': 'chi', 'ツ': 'tsu', 'テ': 'te', 'ト': 'to',
    'ナ': 'na', 'ニ': 'ni', 'ヌ': 'nu', 'ネ': 'ne', 'ノ': 'no',
    'ハ': 'ha', 'ヒ': 'hi', 'フ': 'fu', 'ヘ': 'he', 'ホ': 'ho',
    'マ': 'ma', 'ミ': 'mi', 'ム': 'mu', 'メ': 'me', 'モ': 'mo',
    'ヤ': 'ya', 'ユ': 'yu', 'ヨ': 'yo',
    'ラ': 'ra', 'リ': 'ri', 'ル': 'ru', 'レ': 're', 'ロ': 'ro',
    'ワ': 'wa', 'ヲ': 'o', 'ン': 'n',
    // Katakana dakuten / handakuten
    'ガ': 'ga', 'ギ': 'gi', 'グ': 'gu', 'ゲ': 'ge', 'ゴ': 'go',
    'ザ': 'za', 'ジ': 'ji', 'ズ': 'zu', 'ゼ': 'ze', 'ゾ': 'zo',
    'ダ': 'da', 'ヂ': 'ji', 'ヅ': 'zu', 'デ': 'de', 'ド': 'do',
    'バ': 'ba', 'ビ': 'bi', 'ブ': 'bu', 'ベ': 'be', 'ボ': 'bo',
    'パ': 'pa', 'ピ': 'pi', 'プ': 'pu', 'ペ': 'pe', 'ポ': 'po',
    // Katakana yoon & foreign combos
    'キャ': 'kya', 'キュ': 'kyu', 'キョ': 'kyo',
    'シャ': 'sha', 'シュ': 'shu', 'ショ': 'sho',
    'チャ': 'cha', 'チュ': 'chu', 'チョ': 'cho',
    'ニャ': 'nya', 'ニュ': 'nyu', 'ニョ': 'nyo',
    'ヒャ': 'hya', 'ヒュ': 'hyu', 'ヒョ': 'hyo',
    'ミャ': 'mya', 'ミュ': 'myu', 'ミョ': 'myo',
    'リャ': 'rya', 'リュ': 'ryu', 'リョ': 'ryo',
    'ギャ': 'gya', 'ギュ': 'gyu', 'ギョ': 'gyo',
    'ジャ': 'ja', 'ジュ': 'ju', 'ジョ': 'jo',
    'ビャ': 'bya', 'ビュ': 'byu', 'ビョ': 'byo',
    'ピャ': 'pya', 'ピュ': 'pyu', 'ピョ': 'pyo',
    'ティ': 'ti', 'ディ': 'di', 'ファ': 'fa', 'フィ': 'fi', 'フェ': 'fe', 'フォ': 'fo',
    'ウィ': 'wi', 'ウェ': 'we', 'ウォ': 'wo', 'チェ': 'che', 'シェ': 'she', 'ジェ': 'je',
  };
}
