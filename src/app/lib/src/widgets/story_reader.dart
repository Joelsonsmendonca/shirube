import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import 'saved_word_button.dart';

class StoryReader extends StatefulWidget {
  const StoryReader(
      {super.key,
      required this.controller,
      required this.lesson,
      required this.lines,
      required this.onSelect,
      required this.selected,
      required this.withoutHints});
  final GrammarLesson lesson;
  final AppController controller;
  final List<GrammarExample> lines;
  final ValueChanged<GrammarToken> onSelect;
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
  bool translated = false;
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

  Future<void> play({int? only}) async {
    stop();
    final ticket = ++generation;
    final instant = MediaQuery.disableAnimationsOf(context);
    for (final (i, line) in widget.lines.indexed) {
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
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            c.t(widget.lesson.readingLevel == 1
                ? 'library.section.first'
                : 'library.section.readers'),
            style: TextStyle(
              color: palette.accentIndigo,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.lesson.titleFor(c.uiLocale),
            style: TextStyle(
              color: palette.inkPrimary,
              fontSize: 25,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (widget.lesson.readingAgeFor(c.uiLocale) case final age?) ...[
            const SizedBox(height: 5),
            Text(
              age,
              style: TextStyle(color: palette.inkSecondary, fontSize: 13),
            ),
          ],
          if (widget.lesson.summaryFor(c.uiLocale) case final summary?) ...[
            const SizedBox(height: 8),
            Text(
              summary,
              style: TextStyle(
                color: palette.inkSecondary,
                fontSize: 16,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(c.t('lesson.reading_hint'),
              style: TextStyle(fontSize: 17, color: palette.inkSecondary)),
          Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
            PopupMenuButton<FuriganaMode>(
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
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(c.t('reader.${mode.name}'),
                        style: TextStyle(color: palette.accentIndigo)))),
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
            TextButton.icon(
                onPressed: active != null
                    ? stop
                    : widget.lines.asMap().keys.any(available)
                        ? () => play()
                        : null,
                icon: Icon(active == null ? Icons.play_arrow : Icons.stop),
                label:
                    Text(c.t(active == null ? 'reader.play' : 'reader.stop'))),
            TextButton(
                onPressed: () => setState(() => translated = !translated),
                child: Text(c.t(translated
                    ? 'lesson.hide_translation'
                    : 'lesson.show_translation'))),
          ]),
          if (widget.lesson.beforeReading.isNotEmpty) ...[
            const SizedBox(height: 8),
            ExpansionTile(
                initiallyExpanded: true,
                title: Text(c.t('reader.before')),
                children: [
                  for (final id in widget.lesson.beforeReading)
                    if (c.content.readingVocab[id] case final word?)
                      ListTile(
                        title: Text(word.surface),
                        subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(spacing: 8, children: [
                                if (word.surface != word.kana) Text(word.kana),
                                Text(word.translationFor(c.uiLocale)),
                              ]),
                              if (word.descriptionFor(c.uiLocale)
                                  case final description?)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    description,
                                    style: TextStyle(
                                      color: palette.inkSecondary,
                                      fontSize: 13,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              SavedWordButton(c, word.toWordEntry(),
                                  readingId: widget.lesson.id),
                            ]),
                        trailing: IconButton(
                            tooltip: c.t('lesson.listen'),
                            icon: const Icon(Icons.volume_up_rounded),
                            onPressed: () => _hearWord(word)),
                        onTap: () => _hearWord(word),
                      ),
                ]),
          ],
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
                      for (final scene in widget.lesson.scenes)
                        if (scene.lines.first == line && scene.image != null)
                          Image.asset(scene.image!,
                              semanticLabel: scene.altFor(c.uiLocale),
                              errorBuilder: (context, error, stack) {
                            debugPrint(
                                'STORY_IMAGE_UNAVAILABLE: ${widget.lesson.id}');
                            return const SizedBox.shrink();
                          }),
                      Semantics(
                          label: line.sentence,
                          excludeSemantics: true,
                          child: Wrap(spacing: 4, runSpacing: 6, children: [
                            for (final token in line.tokens)
                              _word(
                                  token,
                                  mode,
                                  known,
                                  size,
                                  palette,
                                  highlights[token.wordId] ??
                                      TokenStudyHighlight.none),
                          ])),
                      Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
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
                          padding: const EdgeInsets.only(left: 10, bottom: 6),
                          child: Text(
                            _pronunciation(line),
                            style: TextStyle(
                              color: palette.inkSecondary,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ),
                      if (translated)
                        Text(line.translationFor(c.uiLocale),
                            style: TextStyle(
                                fontSize: 15, color: palette.inkSecondary)),
                    ])),
          if (widget.lesson.notes.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              c.t('reader.notes'),
              style: TextStyle(
                color: palette.inkPrimary,
                fontSize: 19,
                fontWeight: FontWeight.w600,
              ),
            ),
            for (final note in widget.lesson.notes)
              Container(
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.elevatedSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      note.titleFor(c.uiLocale),
                      style: TextStyle(
                        color: palette.inkPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      note.bodyFor(c.uiLocale),
                      style: TextStyle(
                        color: palette.inkSecondary,
                        height: 1.45,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _source(note),
                      icon: const Icon(Icons.open_in_new),
                      label: Text(c.t('reader.source', {
                        'source': note.sourceLabel,
                        'date': note.accessedOn,
                      })),
                    ),
                  ],
                ),
              ),
          ],
        ]);
      });

  Future<void> _hearWord(StoryVocabEntry word) async {
    stop();
    final played = await c.playWordAudio(word.audio ?? word.id);
    if (!played && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(c.t('reader.audio_error'))));
    }
  }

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

  Widget _word(GrammarToken token, FuriganaMode mode, Set<String> known,
          double size, ShirubePalette palette, TokenStudyHighlight highlight) =>
      InkWell(
          onTap: () => widget.onSelect(token),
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
                          Visibility(
                              visible:
                                  RubyText.shouldShowRuby(segment, mode, known),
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
