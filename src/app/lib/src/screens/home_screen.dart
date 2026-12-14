import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import 'confusable_pairs_screen.dart';
import 'kana_sprint_screen.dart';
import 'kana_studio_screen.dart';
import 'lesson_player_screen.dart';
import 'notebook_screen.dart';
import 'placement_quiz_screen.dart';
import 'review_session_screen.dart';
import 'study_path_screen.dart';
import 'visual_cues_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    this.onOpenSettings,
  });

  final AppController controller;
  final VoidCallback? onOpenSettings;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedScript = 'hiragana';

  Future<void> _openBatch(BuildContext context, StudyBatch batch) async {
    await widget.controller.unlockBatchManually(batch.id);
    if (!context.mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            KanaStudioScreen(controller: widget.controller, batch: batch),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openReview(
    BuildContext context, {
    ReviewCategoryFilter filter = ReviewCategoryFilter.all,
  }) async {
    final c = widget.controller;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReviewSessionScreen(
          controller: c,
          filter: filter,
          includeRecognition:
              filter == ReviewCategoryFilter.all && !c.reviewWritingOnly,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openCustomReview(
    BuildContext context,
    List<ReviewTask> tasks,
    String emptyKey,
  ) async {
    final c = widget.controller;
    if (tasks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(c.t(emptyKey))),
      );
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReviewSessionScreen(
          controller: c,
          customTasks: tasks,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openRecentMistakes(BuildContext context) => _openCustomReview(
        context,
        widget.controller.recentMistakeTasks(),
        'review.mistakes_empty',
      );

  Future<void> _openWeakPoints(BuildContext context) async {
    final c = widget.controller;
    final tasks = c.weakPointReviewTasks();
    if (tasks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(c.t('review.weak_empty'))),
      );
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReviewSessionScreen(
          controller: c,
          customTasks: tasks,
          isWeakPoints: true,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _showReviewOptionsSheet(BuildContext context) async {
    final c = widget.controller;
    final palette = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                c.t('review.filter_title'),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  FilledButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _openReview(context, filter: ReviewCategoryFilter.all);
                    },
                    child: Text(c.t('review.filter_all')),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _openReview(context,
                          filter: ReviewCategoryFilter.reading);
                    },
                    child: Text(c.t('review.filter_reading')),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _openReview(context,
                          filter: ReviewCategoryFilter.writing);
                    },
                    child: Text(c.t('review.filter_writing')),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _openReview(context, filter: ReviewCategoryFilter.words);
                    },
                    child: Text(c.t('review.filter_words')),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _openReview(context,
                          filter: ReviewCategoryFilter.grammar);
                    },
                    child: Text(c.t('review.filter_grammar')),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 10),
              ListTile(
                key: const Key('review.short_session'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.timer_outlined, color: palette.hankoSeal),
                title: Text(c.t('review.short_title')),
                subtitle: Text(
                  c.t('review.short_subtitle', <String, Object>{
                    'count': AppController.shortSessionTasks
                  }),
                  style: TextStyle(fontSize: 12.5, color: palette.inkSecondary),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _openCustomReview(
                    context,
                    c.shortSessionReviewTasks(),
                    'review.short_empty',
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.track_changes_rounded,
                  color: palette.hankoSeal,
                ),
                title: Text(c.t('review.weak_title')),
                subtitle: Text(
                  c.t('review.weak_subtitle'),
                  style: TextStyle(fontSize: 12.5, color: palette.inkSecondary),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _openWeakPoints(context);
                },
              ),
              ListTile(
                key: const Key('review.recent_mistakes'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.history_rounded, color: palette.hankoSeal),
                title: Text(c.t('review.mistakes_title')),
                subtitle: Text(
                  c.t('review.mistakes_subtitle'),
                  style: TextStyle(fontSize: 12.5, color: palette.inkSecondary),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _openRecentMistakes(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openNotebook(BuildContext context, {StudyBatch? batch}) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PracticeNotebookScreen(
          controller: widget.controller,
          initialBatch: batch,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openPlacement(BuildContext context, String script) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PlacementQuizScreen(
          controller: widget.controller,
          script: script,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openConfusableDrill(
    BuildContext context, {
    required String script,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ConfusablePairsScreen(
          controller: widget.controller,
          initialScript: script == 'katakana' ? 'katakana' : 'hiragana',
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openSprint(BuildContext context, {String? script}) async {
    final scope = switch (script) {
      'hiragana' => KanaSprintScope.hiragana,
      'katakana' => KanaSprintScope.katakana,
      _ => KanaSprintScope.allStudied,
    };
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => KanaSprintScreen(
          controller: widget.controller,
          initialScope: scope,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openVisualCues(
    BuildContext context, {
    String? script,
    StudyBatch? batch,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => VisualCuesScreen(
          controller: widget.controller,
          initialScript: script == 'katakana' ? 'katakana' : 'hiragana',
          initialBatch: batch,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openLesson(BuildContext context, GrammarLesson lesson) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            LessonPlayerScreen(controller: widget.controller, lesson: lesson),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openBatchSheet(BuildContext context, StudyBatch batch) async {
    final c = widget.controller;
    final palette = context.palette;
    final items = c.itemsForBatch(batch);
    final completed = c.batchProgress.isCompleted(batch.id);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      batch.titleFor(c.uiLocale),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                  ),
                  if (completed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color:
                            palette.strokeOverlayMatch.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        c.t('home.node_done'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: palette.strokeOverlayMatch,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: items.map((item) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: () => c.playItemAudio(item),
                    child: Container(
                      width: 56,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: palette.sheetSurface,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: palette.hairline),
                      ),
                      child: Column(
                        children: <Widget>[
                          Text(
                            item.symbol,
                            style: TextStyle(
                              fontFamily: 'NotoSerifJP',
                              fontSize: 22,
                              color: palette.inkPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.reading,
                            style: TextStyle(
                              fontSize: 11,
                              color: palette.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _openNotebook(context, batch: batch);
                      },
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: Text(
                        c.t('notebook.short'),
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                  if (batch.script != 'kanji') ...<Widget>[
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _openVisualCues(context, batch: batch);
                        },
                        icon: const Icon(Icons.lightbulb_outline_rounded,
                            size: 18),
                        label: Text(
                          c.t('cues.short'),
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _openBatch(context, batch);
                },
                child: Text(c.t('home.node_practice')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<_PathUnit> _buildUnits(
    AppController c,
    String script,
    List<StudyBatch> batches,
  ) {
    if (script == 'kanji') {
      final units = <_PathUnit>[];
      const chunkSize = 4;
      for (var i = 0; i < batches.length; i += chunkSize) {
        final chunk = batches.sublist(
          i,
          (i + chunkSize).clamp(0, batches.length),
        );
        final num = (i ~/ chunkSize) + 1;
        units.add(_PathUnit(
          number: num,
          name: c.t('home.unit_kanji_group', <String, Object>{'n': num}),
          tone: num.isOdd ? _UnitTone.hanko : _UnitTone.indigo,
          batches: chunk,
        ));
      }
      return units;
    }

    final basics = <StudyBatch>[];
    final core = <StudyBatch>[];
    final dakuten = <StudyBatch>[];
    final yoon = <StudyBatch>[];

    for (final b in batches) {
      if (b.id.contains('dakuten')) {
        dakuten.add(b);
      } else if (b.id.contains('yoon')) {
        yoon.add(b);
      } else if (basics.length < 4) {
        basics.add(b);
      } else {
        core.add(b);
      }
    }

    final units = <_PathUnit>[];
    var n = 1;
    if (basics.isNotEmpty) {
      units.add(_PathUnit(
        number: n++,
        name: c.t('home.unit_basics'),
        tone: script == 'katakana' ? _UnitTone.moss : _UnitTone.indigo,
        batches: basics,
      ));
    }
    if (core.isNotEmpty) {
      units.add(_PathUnit(
        number: n++,
        name: c.t('home.unit_core'),
        tone: _UnitTone.hanko,
        batches: core,
      ));
    }
    if (dakuten.isNotEmpty) {
      units.add(_PathUnit(
        number: n++,
        name: c.t('home.unit_dakuten'),
        tone: _UnitTone.indigo,
        batches: dakuten,
      ));
    }
    if (yoon.isNotEmpty) {
      units.add(_PathUnit(
        number: n++,
        name: c.t('home.unit_yoon'),
        tone: _UnitTone.moss,
        batches: yoon,
      ));
    }
    return units;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    final activeBatch = c.activeBatch;
    final streak = c.streak;
    final script = _selectedScript == 'kanji' && !c.kanjiOpen
        ? 'hiragana'
        : _selectedScript;
    final batches = c.catalog.batches.where((b) => b.script == script).toList();
    final units = _buildUnits(c, script, batches);
    final confusables =
        c.catalog.confusablePairs.where((g) => g.script == script).toList();
    final suggested = c.suggestedLesson ?? c.suggestedReading;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 860;

        final pathColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (!isDesktop) ...<Widget>[
              _ReviewCard(
                controller: c,
                onOpenReview: () => _openReview(context),
                onOpenFilter: () => _showReviewOptionsSheet(context),
                onOpenWeakPoints: () => _openWeakPoints(context),
                onOpenMistakes: () => _openRecentMistakes(context),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openSprint(context),
                      icon: const Icon(Icons.menu_book_rounded, size: 18),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(c.t('sprint.short'), maxLines: 1),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openVisualCues(context, script: script),
                      icon:
                          const Icon(Icons.lightbulb_outline_rounded, size: 18),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(c.t('cues.title'), maxLines: 1),
                      ),
                    ),
                  ),
                ],
              ),
              if (suggested != null) ...<Widget>[
                const SizedBox(height: 12),
                _LessonCard(
                  controller: c,
                  lesson: suggested,
                  onOpen: () => _openLesson(context, suggested),
                ),
              ],
              if (c.playlistUrl != null) ...<Widget>[
                const SizedBox(height: 12),
                _ListenCard(controller: c),
              ],
              const SizedBox(height: 16),
            ],
            for (var uIdx = 0; uIdx < units.length; uIdx++) ...<Widget>[
              _UnitBanner(
                controller: c,
                unit: units[uIdx],
                onOpenNotebook: () => _openNotebook(
                  context,
                  batch: units[uIdx].batches.first,
                ),
              ),
              const SizedBox(height: 12),
              _WindingUnitPath(
                controller: c,
                unit: units[uIdx],
                activeBatchId: activeBatch.id,
                showConfusableStation: uIdx == 0 && confusables.isNotEmpty,
                onTapBatch: (batch, isActive) {
                  if (isActive) {
                    _openBatch(context, batch);
                  } else {
                    _openBatchSheet(context, batch);
                  }
                },
                onTapBatchDetails: (batch) => _openBatchSheet(context, batch),
                onTapConfusables: () =>
                    _openConfusableDrill(context, script: script),
              ),
              const SizedBox(height: 22),
            ],
            if (!isDesktop && script != 'kanji') ...<Widget>[
              _PlacementCard(
                controller: c,
                script: script,
                onOpen: () => _openPlacement(context, script),
              ),
              const SizedBox(height: 28),
            ] else
              const SizedBox(height: 28),
          ],
        );

        final sidePanel = SizedBox(
          width: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _ReviewCard(
                controller: c,
                onOpenReview: () => _openReview(context),
                onOpenFilter: () => _showReviewOptionsSheet(context),
                onOpenWeakPoints: () => _openWeakPoints(context),
                onOpenMistakes: () => _openRecentMistakes(context),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openSprint(context),
                      icon: const Icon(Icons.menu_book_rounded, size: 17),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(c.t('sprint.short'), maxLines: 1),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openVisualCues(context, script: script),
                      icon:
                          const Icon(Icons.lightbulb_outline_rounded, size: 17),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(c.t('cues.title'), maxLines: 1),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _NotebookSideCard(
                controller: c,
                onOpenNotebook: () => _openNotebook(context),
                onOpenWeakPoints: () => _openWeakPoints(context),
              ),
              if (suggested != null) ...<Widget>[
                const SizedBox(height: 12),
                _LessonCard(
                  controller: c,
                  lesson: suggested,
                  onOpen: () => _openLesson(context, suggested),
                ),
              ],
              if (c.playlistUrl != null) ...<Widget>[
                const SizedBox(height: 12),
                _ListenCard(controller: c),
              ],
              if (script != 'kanji') ...<Widget>[
                const SizedBox(height: 12),
                _PlacementCard(
                  controller: c,
                  script: script,
                  onOpen: () => _openPlacement(context, script),
                ),
              ],
            ],
          ),
        );

        return Stack(
          children: <Widget>[
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                  children: <Widget>[
                    // Clean Proposal A header: logo + title + streak + goal pills
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/images/shirube_logo.png',
                            width: 38,
                            height: 38,
                            cacheWidth: 114,
                            cacheHeight: 114,
                            fit: BoxFit.cover,
                            semanticLabel: 'Shirube',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            c.t('app.title'),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: palette.inkPrimary,
                            ),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => StudyPathScreen(controller: c),
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 11, vertical: 7),
                            decoration: BoxDecoration(
                              color: palette.sheetSurface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: palette.hairline),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Icon(Icons.local_fire_department_rounded,
                                    size: 16, color: palette.streakGold),
                                const SizedBox(width: 5),
                                Text(
                                  c.t('home.streak_days', <String, Object>{
                                    'days': streak.currentDays,
                                  }),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: palette.inkPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Script switcher + path shortcut
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        SegmentedButton<String>(
                          showSelectedIcon: false,
                          segments: <ButtonSegment<String>>[
                            ButtonSegment<String>(
                              value: 'hiragana',
                              label: Text(c.t('home.hiragana')),
                            ),
                            ButtonSegment<String>(
                              value: 'katakana',
                              label: Text(c.t('home.katakana')),
                            ),
                            if (c.kanjiOpen)
                              ButtonSegment<String>(
                                value: 'kanji',
                                label: Text(c.t('home.kanji')),
                              ),
                          ],
                          selected: <String>{script},
                          onSelectionChanged: (next) {
                            setState(() => _selectedScript = next.first);
                          },
                        ),
                        if (!c.kanjiOpen)
                          TextButton.icon(
                            onPressed: () => _openPlacement(context, script),
                            icon: const Icon(Icons.lock_open_rounded, size: 15),
                            label: Text(c.t('home.kanji_locked_action')),
                          ),
                      ],
                    ),
                    if (c.showLaunchUpdateBanner &&
                        c.launchDetectedUpdate != null) ...<Widget>[
                      const SizedBox(height: 12),
                      _UpdateBanner(
                        controller: c,
                        version: c.launchDetectedUpdate!.latestVersion,
                        onView: widget.onOpenSettings,
                        onDismiss: c.dismissLaunchUpdateBanner,
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (isDesktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(child: pathColumn),
                          const SizedBox(width: 24),
                          sidePanel,
                        ],
                      )
                    else
                      pathColumn,
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

enum _UnitTone { indigo, hanko, moss }

class _PathUnit {
  const _PathUnit({
    required this.number,
    required this.name,
    required this.tone,
    required this.batches,
  });

  final int number;
  final String name;
  final _UnitTone tone;
  final List<StudyBatch> batches;
}

class _UnitBanner extends StatelessWidget {
  const _UnitBanner({
    required this.controller,
    required this.unit,
    required this.onOpenNotebook,
  });

  final AppController controller;
  final _PathUnit unit;
  final VoidCallback onOpenNotebook;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final doneCount =
        unit.batches.where((b) => c.batchProgress.isCompleted(b.id)).length;
    final (Color start, Color end) = switch (unit.tone) {
      _UnitTone.indigo => (const Color(0xFF27447A), const Color(0xFF1C2E52)),
      _UnitTone.hanko => (const Color(0xFF8B2B26), const Color(0xFF5E1D1A)),
      _UnitTone.moss => (const Color(0xFF255941), const Color(0xFF193C2C)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[start, end],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  c.t('home.unit_title', <String, Object>{
                    'n': unit.number,
                    'name': unit.name,
                  }),
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFFDFBF6),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  c.t('home.unit_progress', <String, Object>{
                    'done': doneCount,
                    'total': unit.batches.length,
                  }),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: const Color(0xFFFDFBF6).withValues(alpha: 0.84),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFFDFBF6),
              side: BorderSide(
                color: const Color(0xFFFDFBF6).withValues(alpha: 0.35),
              ),
              backgroundColor: const Color(0xFFFDFBF6).withValues(alpha: 0.1),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            onPressed: onOpenNotebook,
            icon: const Icon(Icons.edit_note_rounded, size: 16),
            label: Text(
              c.t('notebook.short'),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _WindingUnitPath extends StatelessWidget {
  const _WindingUnitPath({
    required this.controller,
    required this.unit,
    required this.activeBatchId,
    required this.showConfusableStation,
    required this.onTapBatch,
    required this.onTapBatchDetails,
    required this.onTapConfusables,
  });

  final AppController controller;
  final _PathUnit unit;
  final String activeBatchId;
  final bool showConfusableStation;
  final void Function(StudyBatch batch, bool isActive) onTapBatch;
  final ValueChanged<StudyBatch> onTapBatchDetails;
  final VoidCallback onTapConfusables;

  static const List<double> _offsets = <double>[-36, 44, 24, -44, 0];

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    final startLabel = c.batchProgress.completedBatchIds.isEmpty
        ? c.t('study.start_session')
        : c.t('study.continue_batch');

    final rows = <Widget>[];
    for (var i = 0; i < unit.batches.length; i++) {
      final batch = unit.batches[i];
      final items = c.itemsForBatch(batch);
      final leadGlyph = items.isNotEmpty ? items.first.symbol : 'あ';
      final completed = c.batchProgress.isCompleted(batch.id);
      final isActive = batch.id == activeBatchId && !completed;
      final dx = _offsets[i % _offsets.length];

      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Transform.translate(
            offset: Offset(dx, 0),
            child: Column(
              children: <Widget>[
                if (isActive) ...<Widget>[
                  FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => onTapBatch(batch, true),
                    child: Text(
                      startLabel,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                _StoneNode(
                  glyph: leadGlyph,
                  completed: completed,
                  isActive: isActive,
                  isSpecial: false,
                  onTap: () => onTapBatch(batch, isActive),
                  onLongPress: () => onTapBatchDetails(batch),
                ),
                const SizedBox(height: 6),
                Text(
                  batch.titleFor(c.uiLocale),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.inkPrimary,
                  ),
                ),
                Text(
                  items.map((e) => e.symbol).take(5).join(' '),
                  style: TextStyle(
                    fontFamily: 'NotoSerifJP',
                    fontSize: 12,
                    color: palette.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (showConfusableStation) {
      final dx = _offsets[unit.batches.length % _offsets.length];
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Transform.translate(
            offset: Offset(dx, 0),
            child: Column(
              children: <Widget>[
                _StoneNode(
                  glyph: '⇄',
                  completed: false,
                  isActive: false,
                  isSpecial: true,
                  onTap: onTapConfusables,
                ),
                const SizedBox(height: 6),
                Text(
                  c.t('confusable.title'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: rows,
    );
  }
}

class _StoneNode extends StatelessWidget {
  const _StoneNode({
    required this.glyph,
    required this.completed,
    required this.isActive,
    required this.isSpecial,
    required this.onTap,
    this.onLongPress,
  });

  final String glyph;
  final bool completed;
  final bool isActive;
  final bool isSpecial;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final size = isActive ? 78.0 : 68.0;
    final Color fill;
    final Color fg;
    final Color border;
    if (isActive) {
      fill = palette.accentIndigo;
      fg = Colors.white;
      border = palette.accentIndigo;
    } else if (completed) {
      fill = palette.strokeOverlayMatch;
      fg = Colors.white;
      border = palette.strokeOverlayMatch;
    } else if (isSpecial) {
      fill = palette.hankoSeal;
      fg = Colors.white;
      border = palette.hankoSeal;
    } else {
      fill = palette.sheetSurface;
      fg = palette.inkSecondary;
      border = palette.hairline;
    }

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill,
              border: Border.all(color: border, width: 1.5),
              boxShadow: <BoxShadow>[
                if (isActive)
                  BoxShadow(
                    color: palette.accentIndigo.withValues(alpha: 0.28),
                    blurRadius: 0,
                    spreadRadius: 6,
                  ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  offset: const Offset(0, 4),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Text(
              glyph,
              style: TextStyle(
                fontFamily: 'NotoSerifJP',
                fontSize: isActive ? 32 : 27,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
          if (completed)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.canvasBackground,
                  border: Border.all(
                    color: palette.strokeOverlayMatch,
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: palette.strokeOverlayMatch,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.controller,
    required this.onOpenReview,
    required this.onOpenFilter,
    required this.onOpenWeakPoints,
    required this.onOpenMistakes,
  });

  final AppController controller;
  final VoidCallback onOpenReview;
  final VoidCallback onOpenFilter;
  final VoidCallback onOpenWeakPoints;
  final VoidCallback onOpenMistakes;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    final due = c.dueReviewCount;
    final forecast = c.reviewForecast;
    final notStarted = due == 0 && forecast.nextDate == null;

    final String message;
    if (due > 0) {
      message = c.t('home.review_due_today', <String, Object>{'count': due});
    } else if (notStarted) {
      message = c.t('home.review_not_started');
    } else if (forecast.daysUntilNext == 1) {
      message = c.t(
        'home.review_next_tomorrow',
        <String, Object>{'count': forecast.nextCount},
      );
    } else {
      message = c.t(
        'home.review_next_in_days',
        <String, Object>{
          'days': forecast.daysUntilNext!,
          'count': forecast.nextCount,
        },
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.sheetSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: due > 0 ? palette.accentIndigo : palette.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (due > 0) ...<Widget>[
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: palette.hankoSeal.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$due',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: palette.hankoSeal,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: due > 0 ? FontWeight.w600 : FontWeight.w400,
                    color: due > 0 ? palette.inkPrimary : palette.inkSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (due > 0) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton(
                    onPressed: onOpenReview,
                    child: Text(c.t('home.review_now')),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: c.t('review.filter_title'),
                  onPressed: onOpenFilter,
                  icon: const Icon(Icons.tune_rounded, size: 18),
                ),
              ],
            ),
          ] else if (!notStarted) ...<Widget>[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: onOpenWeakPoints,
                  icon: const Icon(Icons.track_changes_rounded, size: 16),
                  label: Text(c.t('review.weak_title')),
                ),
                OutlinedButton.icon(
                  key: const Key('home.recent_mistakes'),
                  onPressed: onOpenMistakes,
                  icon: const Icon(Icons.history_rounded, size: 16),
                  label: Text(c.t('review.mistakes_title')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _NotebookSideCard extends StatelessWidget {
  const _NotebookSideCard({
    required this.controller,
    required this.onOpenNotebook,
    required this.onOpenWeakPoints,
  });

  final AppController controller;
  final VoidCallback onOpenNotebook;
  final VoidCallback onOpenWeakPoints;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.sheetSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            c.t('notebook.title'),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: palette.inkPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            c.t('notebook.no_fsrs_note'),
            style: TextStyle(fontSize: 12.5, color: palette.inkSecondary),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onOpenNotebook,
            icon: const Icon(Icons.edit_note_rounded, size: 18),
            label: Text(c.t('notebook.open_in')),
          ),
          if (c.learnedStudyItems.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onOpenWeakPoints,
              icon: const Icon(Icons.track_changes_rounded, size: 16),
              label: Text(c.t('review.weak_title')),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlacementCard extends StatelessWidget {
  const _PlacementCard({
    required this.controller,
    required this.script,
    required this.onOpen,
  });

  final AppController controller;
  final String script;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    final scriptName =
        script == 'katakana' ? c.t('home.katakana') : c.t('home.hiragana');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.sheetSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            c.t('placement.title', <String, Object>{'script': scriptName}),
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: palette.inkPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            c.t('placement.subtitle'),
            style: TextStyle(fontSize: 12.5, color: palette.inkSecondary),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onOpen,
            child: Text(c.t('placement.start_quiz')),
          ),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({
    required this.controller,
    required this.lesson,
    required this.onOpen,
  });

  final AppController controller;
  final GrammarLesson lesson;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final title = lesson.titleFor(controller.uiLocale);
    final summary = lesson.steps.isNotEmpty
        ? lesson.steps.first.bodyFor(controller.uiLocale)
        : '';
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: palette.sheetSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.hairline),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.menu_book_rounded, color: palette.accentIndigo),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: palette.inkPrimary,
                    ),
                  ),
                  if (summary.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 3),
                    Text(
                      summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: palette.inkSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: palette.inkSecondary),
          ],
        ),
      ),
    );
  }
}

class _ListenCard extends StatelessWidget {
  const _ListenCard({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: controller.openPlaylist,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: palette.sheetSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.hairline),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.headphones_rounded, color: palette.accentIndigo),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                controller.t('home.listen_title'),
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
            ),
            Icon(Icons.open_in_new_rounded,
                size: 18, color: palette.inkSecondary),
          ],
        ),
      ),
    );
  }
}

class _UpdateBanner extends StatelessWidget {
  const _UpdateBanner({
    required this.controller,
    required this.version,
    required this.onView,
    required this.onDismiss,
  });

  final AppController controller;
  final String version;
  final VoidCallback? onView;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: palette.elevatedSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.accentIndigo.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.system_update_rounded,
              size: 18, color: palette.accentIndigo),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              controller
                  .t('update.available', <String, Object>{'version': version}),
              style: TextStyle(fontSize: 13, color: palette.inkPrimary),
            ),
          ),
          TextButton(
            onPressed: onView,
            child: Text(controller.t('update.view')),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: controller.t('update.dismiss'),
            onPressed: onDismiss,
            icon: Icon(Icons.close_rounded,
                size: 18, color: palette.inkSecondary),
          ),
        ],
      ),
    );
  }
}
