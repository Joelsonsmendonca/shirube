import 'dart:convert';
import 'dart:typed_data';

import 'package:shirube_core/shirube_core.dart';

import 'story_site_assets.dart';

/// Folktales published as the free web sample (decision items 10, 52 to 55).
/// They are the tales other free Japanese story sites do not already carry.
const List<String> sampleStoryIds = <String>[
  'ja:reading:ninjin',
  'ja:reading:furuya',
  'ja:reading:oniroku',
];

const String siteBaseUrl = 'https://joelsonsmendonca.github.io/shirube/';

/// One site language: its catalog locale, its URL segment under each story,
/// and the code the landing page stores to open in the same language.
class SiteLocale {
  const SiteLocale(
    this.tag,
    this.segment,
    this.landingCode,
    this.endonym,
    this.short,
  );

  final String tag;
  final String segment;
  final String landingCode;
  final String endonym;

  /// Label used on phones, where three endonyms push the bar to two rows.
  final String short;
}

const List<SiteLocale> siteLocales = <SiteLocale>[
  SiteLocale('en', '', 'en', 'English', 'EN'),
  SiteLocale('pt-BR', 'pt-br', 'pt', 'Português', 'PT'),
  SiteLocale('es', 'es', 'es', 'Español', 'ES'),
];

/// Everything the generator writes under `docs/site/`: rendered text files and
/// binary assets copied byte-for-byte from the app bundle.
class StorySiteBuild {
  const StorySiteBuild({required this.files, required this.copies});

  /// Site-relative path -> file contents.
  final Map<String, String> files;

  /// Site-relative target path -> path of the source file, relative to
  /// `src/core`.
  final Map<String, String> copies;
}

/// Reads an app asset (path relative to `src/core`), or returns null when the
/// file does not exist so the page can leave that control out.
typedef AssetReader = Uint8List? Function(String path);

class StorySite {
  StorySite({
    required this.content,
    required this.i18n,
    required this.readAsset,
  });

  final StudyContent content;
  final LocaleRegistry i18n;
  final AssetReader readAsset;

  static const String _appAssets = '../app/';

  StorySiteBuild build() {
    final stories = <GrammarLesson>[
      for (final id in sampleStoryIds)
        content.readings.firstWhere(
          (r) => r.id == id,
          orElse: () => throw DomainError(
            'CATALOG_INVALID_FIELD',
            <String, Object?>{'field': 'sampleStoryIds:$id'},
          ),
        ),
    ];
    final files = <String, String>{
      'stories/assets/story.css': storyCss,
      'stories/assets/story.js': storyJs,
    };
    final copies = <String, String>{};
    for (final story in stories) {
      for (final locale in siteLocales) {
        final page = _StoryPage(this, story, stories, locale, copies);
        files[pagePath(story, locale)] = page.render();
      }
    }
    return StorySiteBuild(files: files, copies: copies);
  }

  static String slugOf(GrammarLesson story) =>
      story.id.split(':').last.replaceAll('_', '-');

  static String storyDir(GrammarLesson story, SiteLocale locale) =>
      locale.segment.isEmpty
          ? 'stories/${slugOf(story)}/'
          : 'stories/${slugOf(story)}/${locale.segment}/';

  static String pagePath(GrammarLesson story, SiteLocale locale) =>
      '${storyDir(story, locale)}index.html';

  Uint8List? _asset(String sourcePath) => readAsset(sourcePath);

  late final AudioManifest? _audioManifest = () {
    final bytes = _asset('${_appAssets}assets/audio/manifest.json');
    if (bytes == null) return null;
    return AudioManifest.fromJson(
        jsonDecode(utf8.decode(bytes)) as Map<String, Object?>);
  }();

  /// The app source and site target of a bundled clip; null drops the control.
  ({String source, String target})? _clip(String key) {
    final path = _audioManifest?.pathFor(key);
    if (path == null) return null;
    final source = '${_appAssets}assets/audio/$path';
    if (_asset(source) == null) return null;
    return (
      source: source,
      target: 'stories/assets/audio/${path.split('/').last}'
    );
  }
}

class _StoryPage {
  _StoryPage(this.site, this.story, this.stories, this.locale, this.copies);

  final StorySite site;
  final GrammarLesson story;
  final List<GrammarLesson> stories;
  final SiteLocale locale;
  final Map<String, String> copies;

  late final String _root = '../' *
      StorySite.storyDir(story, locale).split('/').where(_nonEmpty).length;

  static bool _nonEmpty(String s) => s.isNotEmpty;

  String t(String key, [Map<String, Object> params = const {}]) =>
      site.i18n.t(locale.tag, key, params);

  String render() {
    final title = story.titleFor(locale.tag);
    final summary = story.summaryFor(locale.tag) ?? '';
    final pageTitle = t('site.title', <String, Object>{'title': title});
    final description =
        t('site.description', <String, Object>{'summary': summary});
    final canonical = '$siteBaseUrl${StorySite.storyDir(story, locale)}';
    final firstImage = story.scenes
        .map((s) => s.image)
        .whereType<String>()
        .map(_imageTarget)
        .firstOrNull;

    final b = StringBuffer()
      ..writeln('<!doctype html>')
      ..writeln(
          '<html lang="${locale.tag}" data-site-lang="${locale.landingCode}">')
      ..writeln('<head>')
      ..writeln('<meta charset="utf-8">')
      ..writeln(
          '<meta name="viewport" content="width=device-width, initial-scale=1">')
      ..writeln('<title>${esc(pageTitle)}</title>')
      ..writeln('<meta name="description" content="${esc(description)}">')
      ..writeln('<link rel="canonical" href="${esc(canonical)}">');
    for (final other in siteLocales) {
      b.writeln('<link rel="alternate" hreflang="${other.tag}" '
          'href="${esc('$siteBaseUrl${StorySite.storyDir(story, other)}')}">');
    }
    b
      ..writeln('<link rel="alternate" hreflang="x-default" '
          'href="${esc('$siteBaseUrl${StorySite.storyDir(story, siteLocales.first)}')}">')
      ..writeln('<meta property="og:type" content="article">')
      ..writeln('<meta property="og:url" content="${esc(canonical)}">')
      ..writeln('<meta property="og:title" content="${esc(pageTitle)}">')
      ..writeln(
          '<meta property="og:description" content="${esc(description)}">')
      ..writeln(
          '<meta property="og:locale" content="${locale.tag.replaceAll('-', '_')}">');
    if (firstImage != null) {
      b
        ..writeln(
            '<meta property="og:image" content="${esc('$siteBaseUrl$firstImage')}">')
        ..writeln('<meta name="twitter:card" content="summary_large_image">');
    }
    b
      ..writeln('<meta name="theme-color" content="#050608">')
      ..writeln(
          '<link rel="icon" type="image/png" href="${_root}assets/shirube_logo.png">')
      ..writeln('<link rel="preconnect" href="https://fonts.googleapis.com">')
      ..writeln(
          '<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>')
      ..writeln(
          '<link rel="stylesheet" href="https://fonts.googleapis.com/css2?'
          'family=Inter:wght@400;500;600&amp;family=Shippori+Mincho:wght@500;700&amp;display=swap">')
      ..writeln(
          '<link rel="stylesheet" href="${_root}stories/assets/story.css">')
      // Runs before first paint so translations start folded and the
      // JavaScript-only controls never flash; without JavaScript everything
      // stays readable (edge case: sample page without JavaScript).
      ..writeln("<script>document.documentElement.classList.add('js')</script>")
      ..writeln('<script src="${_root}stories/assets/story.js" defer></script>')
      ..writeln('</head>')
      ..writeln('<body>')
      ..write(_header())
      ..writeln('<main class="story">')
      ..writeln('<header class="story-head">')
      ..writeln('<p class="meta">${esc(t('library.level', <String, Object>{
            'level': story.readingLevel ?? 1
          }))}'
          ' · ${esc(t('library.minutes', <String, Object>{
            'minutes': story.minutes ?? 1
          }))}</p>')
      ..writeln('<h1>${esc(title)}</h1>')
      ..writeln('<p class="summary">${esc(summary)}</p>')
      ..writeln('</header>')
      ..write(_beforeReading())
      ..writeln('<p class="hint">${esc(t('site.tap_hint'))}</p>');
    for (final scene in story.scenes) {
      b.write(_scene(scene));
    }
    b
      ..write(_glossary())
      ..write(_notes())
      ..write(_cta())
      ..write(_moreStories())
      ..writeln('</main>')
      ..write(_footer())
      ..write(_glossSheet())
      ..writeln('</body>')
      ..writeln('</html>');
    return b.toString();
  }

  String _header() {
    final b = StringBuffer()
      ..writeln('<header class="bar">')
      ..writeln(
          '<a class="brand" href="$_root" aria-label="${esc(t('site.home'))}">'
          '<img src="${_root}assets/shirube_logo.png" alt="" width="28" height="28">'
          '<span>Shirube</span></a>')
      ..writeln('<div class="tools">')
      ..writeln(
          '<button type="button" class="furi js-only" aria-pressed="true">'
          '${esc(t('site.furigana'))}</button>')
      ..writeln('<nav class="langs" aria-label="${esc(t('site.language'))}">');
    for (final other in siteLocales) {
      final href = '$_root${StorySite.storyDir(story, other)}';
      final current = other.tag == locale.tag ? ' aria-current="page"' : '';
      b.writeln('<a href="${esc(href)}" hreflang="${other.tag}" '
          'lang="${other.tag}" aria-label="${esc(other.endonym)}"$current>'
          '<span class="long">${esc(other.endonym)}</span>'
          '<span class="short" aria-hidden="true">${esc(other.short)}</span></a>');
    }
    b
      ..writeln('</nav>')
      ..writeln('</div>')
      ..writeln('</header>');
    return b.toString();
  }

  String _beforeReading() {
    final entries = story.beforeReading
        .map((id) => site.content.readingVocab[id])
        .whereType<StoryVocabEntry>()
        .toList();
    if (entries.isEmpty) return '';
    final b = StringBuffer()
      ..writeln('<section class="before" aria-labelledby="before-h">')
      ..writeln('<h2 id="before-h">${esc(t('reader.before'))}</h2>')
      ..writeln('<ul>');
    for (final e in entries) {
      final kana = e.kana == e.surface
          ? ''
          : '<span class="kana" lang="ja">${esc(e.kana)}</span>';
      b.writeln('<li><span class="jp" lang="ja">${esc(e.surface)}</span>$kana'
          '<span class="mean">${esc(e.translationFor(locale.tag))}</span></li>');
    }
    b
      ..writeln('</ul>')
      ..writeln('</section>');
    return b.toString();
  }

  String _scene(StoryScene scene) {
    final b = StringBuffer()..writeln('<section class="scene">');
    final image = scene.image;
    if (image != null) {
      final bytes = site._asset('${StorySite._appAssets}$image');
      if (bytes != null) {
        final target = _imageTarget(image);
        copies[target] = '${StorySite._appAssets}$image';
        final size = webpSize(bytes);
        final dims =
            size == null ? '' : ' width="${size.$1}" height="${size.$2}"';
        final alt = scene.alt == null ? '' : _localized(scene.alt!);
        b.writeln(
            '<figure><img src="$_root${esc(target)}" alt="${esc(alt)}"$dims '
            // Broken art collapses its space instead of leaving a gap (item 51).
            'loading="lazy" decoding="async" onerror="this.closest(\'figure\').remove()"></figure>');
      }
    }
    for (final line in scene.lines) {
      b.write(_line(line));
    }
    b.writeln('</section>');
    return b.toString();
  }

  String _line(GrammarExample line) {
    final clip = site._clip('sentence_${line.audio}');
    final b = StringBuffer()..writeln('<div class="line">');
    b.write('<p class="jp" lang="ja">');
    for (final (i, token) in line.tokens.indexed) {
      if (i > 0) b.write(' ');
      b.write(renderToken(token, locale.tag, _wordAudio(token)));
    }
    b.writeln('</p>');
    b.writeln('<div class="line-tools js-only">');
    if (clip != null) {
      copies[clip.target] = clip.source;
      b.writeln(
          '<button type="button" class="play" data-audio="$_root${esc(clip.target)}" '
          'aria-label="${esc(t('site.listen_line'))}">${esc(t('lesson.listen'))}</button>');
    }
    b.writeln('<button type="button" class="tr-toggle" aria-expanded="false" '
        'data-show="${esc(t('lesson.show_translation'))}" '
        'data-hide="${esc(t('lesson.hide_translation'))}">'
        '${esc(t('lesson.show_translation'))}</button>');
    b
      ..writeln('</div>')
      ..writeln('<p class="tr">${esc(line.translationFor(locale.tag))}</p>')
      ..writeln('</div>');
    return b.toString();
  }

  String? _wordAudio(GrammarToken token) {
    final id = token.wordId;
    if (id == null) return null;
    final audio = site.content.readingVocab[id]?.audio;
    if (audio == null) return null;
    final clip = site._clip('word_$audio');
    if (clip == null) return null;
    copies[clip.target] = clip.source;
    return '$_root${clip.target}';
  }

  String _glossary() {
    final seen = <String>{};
    final entries = <StoryVocabEntry>[];
    for (final line in story.scenes.expand((s) => s.lines)) {
      for (final token in line.tokens) {
        final id = token.wordId;
        if (id == null || !seen.add(id)) continue;
        final entry = site.content.readingVocab[id];
        if (entry != null) entries.add(entry);
      }
    }
    if (entries.isEmpty) return '';
    final b = StringBuffer()
      ..writeln('<section class="glossary" aria-labelledby="words-h">')
      ..writeln('<h2 id="words-h">${esc(t('site.words'))}</h2>')
      ..writeln('<dl>');
    for (final e in entries) {
      b.writeln('<div><dt lang="ja">${esc(e.surface)}'
          '<span class="kana">${esc(_reading(e))}</span></dt>'
          '<dd>${esc(e.translationFor(locale.tag))}</dd></div>');
    }
    b
      ..writeln('</dl>')
      ..writeln('</section>');
    return b.toString();
  }

  String _notes() {
    if (story.notes.isEmpty) return '';
    final b = StringBuffer()
      ..writeln('<section class="notes" aria-labelledby="notes-h">')
      ..writeln('<h2 id="notes-h">${esc(t('reader.notes'))}</h2>');
    for (final note in story.notes) {
      final source = t('reader.source', <String, Object>{
        'source': note.sourceLabel,
        'date': note.accessedOn,
      });
      b.writeln('<article><h3>${esc(note.titleFor(locale.tag))}</h3>'
          '<p>${esc(note.bodyFor(locale.tag))}</p>'
          '<p class="source"><a href="${esc(note.sourceUrl)}" rel="noopener" target="_blank">'
          '${esc(source)}</a></p></article>');
    }
    b.writeln('</section>');
    return b.toString();
  }

  String _cta() => '<section class="cta">\n'
      '<h2>${esc(t('site.cta_title'))}</h2>\n'
      '<p>${esc(t('site.cta_body'))}</p>\n'
      '<a class="btn" href="$_root#download">${esc(t('site.cta_button'))}</a>\n'
      '</section>\n';

  String _moreStories() {
    final others = stories.where((s) => s.id != story.id).toList();
    if (others.isEmpty) return '';
    final b = StringBuffer()
      ..writeln('<nav class="more" aria-labelledby="more-h">')
      ..writeln('<h2 id="more-h">${esc(t('site.more'))}</h2>')
      ..writeln('<ul>');
    for (final other in others) {
      b.writeln('<li><a href="$_root${esc(StorySite.storyDir(other, locale))}">'
          '<strong>${esc(other.titleFor(locale.tag))}</strong>'
          '<span>${esc(other.summaryFor(locale.tag) ?? '')}</span></a></li>');
    }
    b
      ..writeln('</ul>')
      ..writeln('</nav>');
    return b.toString();
  }

  String _footer() {
    final license = story.attribution?.license ?? 'GPL-3.0-or-later';
    final b = StringBuffer()..writeln('<footer class="foot">');
    final attribution = story.attribution;
    if (attribution != null) {
      final url = attribution.sourceUrl;
      b.writeln(url == null
          ? '<p>${esc(attribution.source)}</p>'
          : '<p><a href="${esc(url)}" rel="noopener" target="_blank">'
              '${esc(attribution.source)}</a></p>');
    }
    b
      ..writeln('<p>${esc(t('site.credits', <String, Object>{
            'license': license
          }))}</p>')
      ..writeln('</footer>');
    return b.toString();
  }

  String _glossSheet() => '<div class="sheet" id="gloss" role="dialog" '
      'aria-modal="false" aria-labelledby="gloss-word" hidden>\n'
      '<p class="sheet-word" id="gloss-word" lang="ja"></p>\n'
      '<p class="sheet-read" lang="ja"></p>\n'
      '<p class="sheet-mean"></p>\n'
      '<div class="sheet-tools">'
      '<button type="button" class="sheet-play" hidden>${esc(t('site.listen_word'))}</button>'
      '<button type="button" class="sheet-close">${esc(t('site.close'))}</button>'
      '</div>\n'
      '</div>\n';

  static String _reading(StoryVocabEntry e) =>
      e.kana == e.surface ? e.romaji : '${e.kana} · ${e.romaji}';

  String _imageTarget(String image) =>
      'stories/assets/images/${image.split('/').last}';

  String _localized(Map<String, String> values) =>
      values[locale.tag] ?? values['en'] ?? values.values.first;
}

/// Renders one story token as a tappable word whose ruby sits on its kanji.
/// The word, its reading and its meaning travel as data attributes so the
/// glossary sheet needs no second copy of the catalog.
String renderToken(GrammarToken token, String locale, String? wordAudio) {
  final body = StringBuffer();
  for (final segment in token.effectiveSegments) {
    final ruby = segment.ruby;
    body.write(ruby == null
        ? esc(segment.text)
        : '<ruby>${esc(segment.text)}<rp>(</rp><rt>${esc(ruby)}</rt><rp>)</rp></ruby>');
  }
  final reading = token.kana == null
      ? token.reading ?? ''
      : token.reading == null
          ? token.kana!
          : '${token.kana} · ${token.reading}';
  final audio = wordAudio == null ? '' : ' data-audio="${esc(wordAudio)}"';
  return '${esc(token.leadingPunctuation)}'
      '<button type="button" class="w" data-word="${esc(token.surface)}" '
      'data-read="${esc(reading)}" data-mean="${esc(token.glossFor(locale))}"$audio>'
      '$body</button>'
      '${esc(token.trailingPunctuation)}';
}

String esc(String raw) => raw
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

/// Reads the pixel size from a WebP header (lossy, lossless or extended), so
/// each image reserves its exact space before it loads.
(int, int)? webpSize(Uint8List bytes) {
  if (bytes.length < 30) return null;
  String tag(int at) => String.fromCharCodes(bytes.sublist(at, at + 4));
  if (tag(0) != 'RIFF' || tag(8) != 'WEBP') return null;
  int u16(int at) => bytes[at] | (bytes[at + 1] << 8);
  int u24(int at) => u16(at) | (bytes[at + 2] << 16);
  switch (tag(12)) {
    case 'VP8 ':
      if (bytes[23] != 0x9d || bytes[24] != 0x01 || bytes[25] != 0x2a) {
        return null;
      }
      return (u16(26) & 0x3fff, u16(28) & 0x3fff);
    case 'VP8L':
      if (bytes[20] != 0x2f) return null;
      final bits =
          bytes[21] | (bytes[22] << 8) | (bytes[23] << 16) | (bytes[24] << 24);
      return ((bits & 0x3fff) + 1, ((bits >> 14) & 0x3fff) + 1);
    case 'VP8X':
      return (u24(24) + 1, u24(27) + 1);
  }
  return null;
}
