import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';

class StoryReader extends StatefulWidget {
  const StoryReader(
      {super.key,
      required this.controller,
      required this.lesson,
      required this.lines,
      required this.onSelect,
      required this.onNextStory,
      required this.selected,
      required this.withoutHints});
  final GrammarLesson lesson;
  final ValueChanged<GrammarLesson> onNextStory;
  final AppController controller;
  final List<GrammarExample> lines;
  final void Function(
    GrammarToken token, {
    GrammarExample? line,
    bool attachParticle,
  }) onSelect;
  final GrammarToken? selected;
  final bool withoutHints;
  @override
  State<StoryReader> createState() => StoryReaderState();
}

class StoryReaderState extends State<StoryReader> with WidgetsBindingObserver {
  AppController get c => widget.controller;
  late final keys = [for (final _ in widget.lines) GlobalKey()];
  final missing = <int>{};
  int? active;
  int generation = 0;
  final translated = <StoryScene>{};
  late bool withoutHints = widget.withoutHints;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final scene = c.sceneFor(widget.lesson);
    if (scene > 0 && !withoutHints) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final target = keys[_sceneStart(scene)].currentContext;
        if (target != null) unawaited(Scrollable.ensureVisible(target));
      });
    }
  }

  int _sceneStart(int scene) => widget.lesson.scenes
      .take(scene)
      .fold<int>(0, (n, s) => n + s.lines.length);

  void rememberVisibleScene(ScrollMetrics metrics) {
    final scenes = widget.lesson.scenes;
    if (scenes.length < 2 || metrics.maxScrollExtent <= 0) return;
    final top = Scrollable.of(context).context.findRenderObject()! as RenderBox;
    var current = 0;
    for (var i = 1; i < scenes.length; i++) {
      final line =
          keys[_sceneStart(i)].currentContext?.findRenderObject() as RenderBox?;
      if (line != null &&
          line.localToGlobal(Offset.zero, ancestor: top).dy <=
              metrics.viewportDimension * 0.35) {
        current = i;
      }
    }
    if (metrics.extentAfter == 0) current = scenes.length - 1;
    unawaited(preference(c.rememberScene(widget.lesson, current)));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) stop();
  }

  void stop() {
    generation++;
    if (active != null) {
      setState(() => active = null);
      unawaited(c.stopNarration());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    generation++;
    if (active != null) unawaited(c.stopNarration());
    super.dispose();
  }

  bool available(int i) =>
      widget.lines[i].audio.isNotEmpty && !missing.contains(i);

  Future<void> play({int? only, StoryScene? scene}) async {
    stop();
    final ticket = ++generation;
    final instant = MediaQuery.disableAnimationsOf(context);
    for (final (i, line) in widget.lines.indexed) {
      if (scene != null && !scene.lines.contains(line)) continue;
      if ((only != null && only != i) || !available(i)) continue;
      setState(() => active = i);
      final target = keys[i].currentContext;
      if (target != null && target.mounted && only == null) {
        await Scrollable.ensureVisible(target,
            alignment: 0.35,
            duration:
                instant ? Duration.zero : const Duration(milliseconds: 180));
      }
      if (!mounted || ticket != generation) return;
      final ok = await c.narrate(line.audio);
      if (!mounted || ticket != generation) return;
      if (!ok) missing.add(i);
    }
    setState(() => active = null);
  }

  Future<void> preference(Future<void> change) async {
    try {
      await change;
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(c.t('reader.error'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final palette = context.palette;
        final mode = withoutHints ? FuriganaMode.none : c.furigana;
        final size = const [20.0, 24.0, 28.0, 32.0][c.readerSize];
        final progress = c.progress;
        final known = progress.knownSymbols;
        final highlights = progress.wordHighlights;
        final romaji = c.readerRomaji;
        final story = widget.lesson;
        final prompt = story.guideFor('prompt', c.uiLocale);
        final readings = c.readingStatuses;
        final index =
            readings.indexWhere((entry) => entry.lesson.id == story.id);
        final next = index >= 0 && index + 1 < readings.length
            ? readings[index + 1].lesson
            : null;
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                        c.t(story.readingLevel == 1
                            ? 'library.section.first'
                            : 'library.section.readers'),
                        style: TextStyle(
                            color: palette.inkSecondary, fontSize: 13)),
                    if (story.readingAgeFor(c.uiLocale) case final age?)
                      Text(age,
                          style: TextStyle(
                              color: palette.inkSecondary, fontSize: 13)),
                  ]),
              const SizedBox(height: 6),
              Text(story.titleFor(c.uiLocale),
                  style: TextStyle(
                      color: palette.inkPrimary,
                      fontSize: 26,
                      height: 1.15,
                      fontWeight: FontWeight.w600)),
              if (story.nativeTitle case final title?)
                Text(title,
                    style: TextStyle(
                        fontFamily: 'NotoSerifJP',
                        fontSize: 20,
                        letterSpacing: 2,
                        color: palette.streakGold)),
              const SizedBox(height: 10),
              Text(story.summaryFor(c.uiLocale) ?? c.t('lesson.reading_hint'),
                  style: TextStyle(
                      color: palette.inkSecondary, fontSize: 16, height: 1.45)),
              if (prompt != null || story.beforeReading.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text(c.t('reader.before'),
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 17,
                        color: palette.inkPrimary)),
                if (prompt != null)
                  Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(prompt,
                          style: TextStyle(
                              color: palette.inkSecondary, height: 1.45))),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  for (final id in story.beforeReading)
                    if (c.content.readingVocab[id] case final word?)
                      ActionChip(
                          label: Text(word.surface,
                              style: const TextStyle(
                                  fontFamily: 'NotoSerifJP', fontSize: 17)),
                          onPressed: () {
                            stop();
                            final line = story.examples.firstWhere(
                                (e) => e.tokens.any((t) => t.wordId == id));
                            widget.onSelect(
                              line.tokens.firstWhere((t) => t.wordId == id),
                              line: line,
                              attachParticle: false,
                            );
                          }),
                ]),
              ],
              const SizedBox(height: 12),
              // The furigana label changes length with the mode and the locale;
              // keeping it on its own row stops it from re-wrapping the icons
              // and shifting the text below.
              Align(
                  alignment: Alignment.centerLeft,
                  child: PopupMenuButton<FuriganaMode>(
                      initialValue: mode,
                      onSelected: (value) {
                        setState(() => withoutHints = false);
                        unawaited(preference(c.setFurigana(value)));
                      },
                      itemBuilder: (_) => [
                            for (final value in FuriganaMode.values)
                              PopupMenuItem(
                                  value: value,
                                  child: Text(c.t('reader.${value.name}')))
                          ],
                      child: Ink(
                        decoration: BoxDecoration(
                          color: palette.elevatedSurface,
                          border: Border.all(color: palette.accentIndigo),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(
                                start: 12, end: 8),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              Flexible(
                                  child: Text(c.t('reader.${mode.name}'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          color: palette.inkPrimary))),
                              const SizedBox(width: 4),
                              Icon(Icons.arrow_drop_down_rounded,
                                  color: palette.accentIndigo),
                            ]),
                          ),
                        ),
                      ))),
              Row(children: [
                IconButton(
                    tooltip: c.t('reader.romaji_toggle'),
                    isSelected: romaji,
                    onPressed: () =>
                        unawaited(preference(c.setReaderRomaji(!romaji))),
                    icon: const Icon(Icons.translate),
                    selectedIcon:
                        Icon(Icons.translate, color: palette.accentIndigo)),
                IconButton(
                    tooltip: c.t('reader.smaller'),
                    onPressed: c.readerSize == 0
                        ? null
                        : () => preference(c.setReaderSize(c.readerSize - 1)),
                    icon: const Icon(Icons.text_decrease)),
                IconButton(
                    tooltip: c.t('reader.larger'),
                    onPressed: c.readerSize == 3
                        ? null
                        : () => preference(c.setReaderSize(c.readerSize + 1)),
                    icon: const Icon(Icons.text_increase)),
                const Spacer(),
                Flexible(
                    child: TextButton.icon(
                        onPressed: active != null
                            ? stop
                            : widget.lines.asMap().keys.any(available)
                                ? () => play()
                                : null,
                        icon: Icon(
                            active == null ? Icons.play_arrow : Icons.stop),
                        label: Text(c.t(
                            active == null ? 'reader.play' : 'reader.stop')))),
              ]),
              for (final (i, line) in widget.lines.indexed)
                Container(
                    key: keys[i],
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                        color: active == i ? palette.elevatedSurface : null,
                        borderRadius: BorderRadius.circular(8)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final scene in story.scenes)
                            if (scene.lines.first == line) ...[
                              if (scene.image != null) ...[
                                const SizedBox(height: 18),
                                _illustration(scene),
                              ],
                              if (story.scenes.length > 1)
                                TextButton.icon(
                                    onPressed: active != null
                                        ? stop
                                        : () => play(scene: scene),
                                    icon: Icon(
                                        active != null
                                            ? Icons.stop
                                            : Icons.headphones_rounded,
                                        size: 18),
                                    label: Text(c.t(active != null
                                        ? 'reader.stop'
                                        : 'reader.scene'))),
                            ],
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                    child: Semantics(
                                        label: line.sentence,
                                        excludeSemantics: true,
                                        child: Wrap(
                                            spacing: 4,
                                            runSpacing: 6,
                                            children: [
                                              for (final token in line.tokens)
                                                _word(
                                                    token,
                                                    line,
                                                    RubyText.containsKanji(
                                                        line.sentence),
                                                    mode,
                                                    known,
                                                    size,
                                                    palette,
                                                    highlights[token.wordId] ??
                                                        TokenStudyHighlight
                                                            .none),
                                            ]))),
                                IconButton(
                                    tooltip: c.t(active == i
                                        ? 'reader.stop'
                                        : 'lesson.listen'),
                                    onPressed: !available(i)
                                        ? null
                                        : active == i
                                            ? stop
                                            : () => play(only: i),
                                    icon: Icon(active == i
                                        ? Icons.stop
                                        : Icons.volume_up_rounded)),
                              ]),
                          if (romaji)
                            Padding(
                              padding:
                                  const EdgeInsets.only(left: 2, bottom: 6),
                              child: Text(
                                _pronunciation(line),
                                style: TextStyle(
                                  color: palette.inkSecondary,
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          for (final scene in story.scenes)
                            if (scene.lines.last == line) ...[
                              TextButton.icon(
                                  onPressed: () => setState(() {
                                        if (!translated.remove(scene)) {
                                          translated.add(scene);
                                        }
                                      }),
                                  icon: Icon(
                                      translated.contains(scene)
                                          ? Icons.expand_less
                                          : Icons.translate,
                                      size: 18),
                                  label: Text(c.t(translated.contains(scene)
                                      ? 'lesson.hide_translation'
                                      : 'lesson.show_translation'))),
                              if (translated.contains(scene))
                                Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                        color: palette.elevatedSurface,
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          for (final sentence in scene.lines)
                                            Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 4),
                                                child: Text(
                                                    sentence.translationFor(
                                                        c.uiLocale),
                                                    style: TextStyle(
                                                        color:
                                                            palette.inkPrimary,
                                                        height: 1.5))),
                                        ])),
                            ],
                        ])),
              if (widget.lesson.guide.isNotEmpty) ...[
                const SizedBox(height: 28),
                Text(c.t('reader.about'),
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary)),
                for (final key in ['appeal', 'lesson', 'fact'])
                  if (widget.lesson.guideFor(key, c.uiLocale)
                      case final body?) ...[
                    const SizedBox(height: 18),
                    Text(c.t('reader.$key'),
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: palette.accentIndigo)),
                    const SizedBox(height: 5),
                    Text(body,
                        style: TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            color: palette.inkPrimary)),
                  ],
              ],
              if (story.notes.isNotEmpty) ...[
                if (story.guide.isEmpty) Text(c.t('reader.notes')),
                for (final note in story.notes)
                  Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                                padding: const EdgeInsets.only(top: 9),
                                child: Icon(Icons.circle,
                                    size: 6, color: palette.streakGold)),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Text(note.bodyFor(c.uiLocale),
                                    style: TextStyle(
                                        color: palette.inkPrimary,
                                        height: 1.5,
                                        fontSize: 16))),
                          ])),
                const SizedBox(height: 8),
                for (final note in {
                  for (final note in story.notes) note.sourceUrl: note
                }.values)
                  Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => _source(note),
                        icon: const Icon(Icons.open_in_new, size: 16),
                        label: Text(c.t('reader.source', {
                          'source': note.sourceLabel,
                          'date': note.accessedOn
                        })),
                      )),
              ],
              if (next != null) ...[
                const SizedBox(height: 24),
                Divider(color: palette.hairline),
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.t('reader.next')),
                    subtitle: Text(next.titleFor(c.uiLocale),
                        style:
                            TextStyle(fontSize: 18, color: palette.inkPrimary)),
                    trailing: const Icon(Icons.arrow_forward),
                    onTap: () {
                      stop();
                      widget.onNextStory(next);
                    }),
              ],
            ]);
      });

  Widget _illustration(StoryScene scene) => ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.asset(scene.image!,
            width: double.infinity,
            fit: BoxFit.fitWidth,
            semanticLabel: scene.altFor(c.uiLocale),
            errorBuilder: (context, error, stack) {
          debugPrint('STORY_IMAGE_UNAVAILABLE: ${widget.lesson.id}');
          return const SizedBox.shrink();
        }),
      );

  Future<void> _source(CulturalNote note) async {
    try {
      await c.openNoteSource(note);
    } on DomainError catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(c.errorText(error.code))));
      }
    }
  }

  Widget _word(
          GrammarToken token,
          GrammarExample line,
          bool reserveRuby,
          FuriganaMode mode,
          Set<String> known,
          double size,
          ShirubePalette palette,
          TokenStudyHighlight highlight) =>
      InkWell(
          onTap: () {
            stop();
            widget.onSelect(token, line: line, attachParticle: true);
          },
          child: Container(
            color: identical(token, widget.selected)
                ? palette.elevatedSurface
                : null,
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final segment in [
                        if (token.leadingPunctuation.isNotEmpty)
                          RubySegment(text: token.leadingPunctuation),
                        ...token.effectiveSegments,
                        if (token.trailingPunctuation.isNotEmpty)
                          RubySegment(text: token.trailingPunctuation),
                      ])
                        Column(mainAxisSize: MainAxisSize.min, children: [
                          if (reserveRuby)
                            Visibility(
                                visible: RubyText.shouldShowRuby(
                                    segment, mode, known),
                                maintainSize: true,
                                maintainAnimation: true,
                                maintainState: true,
                                child: Text(segment.ruby ?? ' ',
                                    style: TextStyle(
                                        fontFamily: 'NotoSerifJP',
                                        fontSize: size / 2,
                                        height: 1.25,
                                        color: palette.inkSecondary))),
                          Text(segment.text,
                              style: TextStyle(
                                  fontFamily: 'NotoSerifJP',
                                  fontSize: size,
                                  decoration: segment.text ==
                                              token.leadingPunctuation ||
                                          segment.text ==
                                              token.trailingPunctuation ||
                                          highlight == TokenStudyHighlight.none
                                      ? TextDecoration.none
                                      : TextDecoration.underline,
                                  decorationStyle:
                                      highlight == TokenStudyHighlight.missed
                                          ? TextDecorationStyle.solid
                                          : TextDecorationStyle.dotted,
                                  decorationColor: palette.accentIndigo,
                                  height: 1.35,
                                  color: palette.inkPrimary)),
                        ]),
                    ])),
          ));

  String _pronunciation(GrammarExample line) => line.tokens
      .map((token) =>
          token.reading ??
          (token.kana == null
              ? token.surface
              : RubyText.moraHint(token.kana!, romaji: true)))
      .join(' ');
}
