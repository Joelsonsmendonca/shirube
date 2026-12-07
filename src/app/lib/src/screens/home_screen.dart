import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import 'confusable_pairs_screen.dart';
import 'kana_studio_screen.dart';
import 'lesson_player_screen.dart';
import 'review_session_screen.dart';
import 'study_path_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    final activeBatch = c.activeBatch;
    final streak = c.streak;
    final reviewsDue = c.dueReviewCount > 0;
    final script = _selectedScript == 'kanji' && !c.kanjiOpen
        ? 'hiragana'
        : _selectedScript;
    final batches = c.catalog.batches.where((b) => b.script == script).toList();
    final confusables =
        c.catalog.confusablePairs.where((g) => g.script == script).toList();

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    'assets/images/shirube_logo.png',
                    width: 44,
                    height: 44,
                    cacheWidth: 132,
                    cacheHeight: 132,
                    fit: BoxFit.cover,
                    semanticLabel: 'Shirube',
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        c.t('app.title'),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: palette.inkPrimary,
                        ),
                      ),
                      Text(
                        c.t('app.subtitle'),
                        style: TextStyle(
                            fontSize: 13, color: palette.inkSecondary),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                      const SizedBox(width: 6),
                      Text(
                        c.t('home.streak_days',
                            <String, Object>{'days': streak.currentDays}),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: palette.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (c.showLaunchUpdateBanner &&
                c.launchDetectedUpdate != null) ...<Widget>[
              _UpdateBanner(
                controller: c,
                version: c.launchDetectedUpdate!.latestVersion,
                onView: widget.onOpenSettings,
                onDismiss: c.dismissLaunchUpdateBanner,
              ),
              const SizedBox(height: 14),
            ],
            _PathCard(controller: c),
            const SizedBox(height: 14),
            _ReviewCard(
              controller: c,
              onOpenReview: () => _openReview(context),
              onOpenBatch: () => _openBatch(context, activeBatch),
            ),
            if (c.suggestedLesson ?? c.suggestedReading
                case final lesson?) ...<Widget>[
              const SizedBox(height: 14),
              _LessonCard(
                controller: c,
                lesson: lesson,
                onOpen: () => _openLesson(context, lesson),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: palette.sheetSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.hairline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    activeBatch.titleFor(c.uiLocale),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: palette.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: c.itemsForBatch(activeBatch).map((item) {
                      return Container(
                        width: 46,
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: palette.elevatedSurface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: palette.hairline),
                        ),
                        child: Text(
                          item.symbol,
                          style: TextStyle(
                            fontFamily: 'NotoSerifJP',
                            fontSize: 24,
                            color: palette.inkPrimary,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  _BatchButton(
                    primary: !reviewsDue,
                    label: c.batchProgress.completedBatchIds.isEmpty
                        ? c.t('study.start_session')
                        : c.t('study.continue_batch'),
                    onPressed: () => _openBatch(context, activeBatch),
                  ),
                ],
              ),
            ),
            if (c.playlistUrl != null) ...<Widget>[
              const SizedBox(height: 14),
              _ListenCard(controller: c),
            ],
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  c.t('home.batches_title'),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: palette.inkPrimary,
                  ),
                ),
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
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 640 ? 2 : 1;
                const spacing = 12.0;
                final itemWidth =
                    (constraints.maxWidth - (columns - 1) * spacing) / columns;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: batches.map((batch) {
                    final completed = c.batchProgress.isCompleted(batch.id);
                    final batchItems = c.itemsForBatch(batch);
                    return SizedBox(
                      width: itemWidth,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          await c.unlockBatchManually(batch.id);
                          if (context.mounted) {
                            await _openBatch(context, batch);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: palette.sheetSurface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: completed
                                  ? palette.strokeOverlayMatch
                                  : palette.hairline,
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      batch.titleFor(c.uiLocale),
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: palette.inkPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      batchItems
                                          .map((e) => e.symbol)
                                          .join('  '),
                                      style: TextStyle(
                                        fontFamily: 'NotoSerifJP',
                                        fontSize: 19,
                                        color: palette.inkSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                completed
                                    ? Icons.check_circle_rounded
                                    : Icons.play_circle_outline_rounded,
                                color: completed
                                    ? palette.strokeOverlayMatch
                                    : palette.accentIndigo,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
            if (confusables.isNotEmpty) ...<Widget>[
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      c.t('home.confusables'),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _openConfusableDrill(context),
                    icon: const Icon(Icons.compare_arrows_rounded, size: 16),
                    label: Text(c.t('confusable.title')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...confusables.map((group) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: palette.sheetSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        group.symbols.join(' / '),
                        style: TextStyle(
                          fontFamily: 'NotoSerifJP',
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: palette.inkPrimary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          group.tipFor(c.uiLocale),
                          style: TextStyle(
                              fontSize: 14, color: palette.inkSecondary),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openBatch(BuildContext context, StudyBatch batch) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            KanaStudioScreen(controller: widget.controller, batch: batch),
      ),
    );
  }

  Future<void> _openLesson(BuildContext context, GrammarLesson lesson) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            LessonPlayerScreen(controller: widget.controller, lesson: lesson),
      ),
    );
  }

  Future<void> _openReview(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReviewSessionScreen(controller: widget.controller),
      ),
    );
  }

  Future<void> _openConfusableDrill(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ConfusablePairsScreen(controller: widget.controller),
      ),
    );
  }
}

class _BatchButton extends StatelessWidget {
  const _BatchButton({
    required this.primary,
    required this.label,
    required this.onPressed,
  });

  final bool primary;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final icon = const Icon(Icons.brush_rounded, size: 18);
    return primary
        ? FilledButton.icon(
            onPressed: onPressed, icon: icon, label: Text(label))
        : OutlinedButton.icon(
            onPressed: onPressed, icon: icon, label: Text(label));
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.controller,
    required this.onOpenReview,
    required this.onOpenBatch,
  });

  final AppController controller;
  final VoidCallback onOpenReview;
  final VoidCallback onOpenBatch;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    final forecast = c.reviewForecast;
    final notStarted = forecast.dueToday == 0 && forecast.nextDate == null;

    final String message;
    if (forecast.dueToday > 0) {
      message = c.t('home.review_due_today',
          <String, Object>{'count': forecast.dueToday});
    } else if (notStarted) {
      message = c.t('home.review_not_started');
    } else if (forecast.daysUntilNext == 1) {
      message = c.t('home.review_next_tomorrow',
          <String, Object>{'count': forecast.nextCount});
    } else {
      message = c.t('home.review_next_in_days', <String, Object>{
        'days': forecast.daysUntilNext!,
        'count': forecast.nextCount,
      });
    }

    return Material(
      color: palette.sheetSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: palette.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: notStarted ? onOpenBatch : onOpenReview,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          child: Row(
            children: <Widget>[
              Icon(Icons.replay_rounded, size: 22, color: palette.inkSecondary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      c.t('review.title'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style:
                          TextStyle(fontSize: 14, color: palette.inkSecondary),
                    ),
                  ],
                ),
              ),
              if (forecast.dueToday > 0) ...<Widget>[
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: onOpenReview,
                  child: Text(c.t('home.review_now')),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ListenCard extends StatelessWidget {
  const _ListenCard({required this.controller});

  final AppController controller;

  Future<void> _open(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await controller.openPlaylist();
    } on DomainError catch (err) {
      messenger.showSnackBar(
          SnackBar(content: Text(controller.errorText(err.code))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    return Material(
      color: palette.sheetSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: palette.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          child: Row(
            children: <Widget>[
              Icon(Icons.headphones_rounded,
                  size: 22, color: palette.inkSecondary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      c.t('home.listen_title'),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      c.t('home.listen_subtitle'),
                      style:
                          TextStyle(fontSize: 14, color: palette.inkSecondary),
                    ),
                  ],
                ),
              ),
              Icon(Icons.open_in_new_rounded,
                  size: 18, color: palette.inkSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _PathCard extends StatelessWidget {
  const _PathCard({required this.controller});

  final AppController controller;

  String _goalText() {
    final c = controller;
    final goal = c.dailyGoal;
    if (goal.met) return c.t('goal.met');
    if (!goal.reviewsCleared) {
      return c.t('goal.reviews', <String, Object>{'count': goal.dueToday});
    }
    return c.t('goal.new', <String, Object>{
      'done': goal.newLearnedToday,
      'target': goal.newTarget,
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    final path = c.studyPath;
    final stage = path.current;
    final met = c.dailyGoal.met;
    return Material(
      color: palette.sheetSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: palette.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => StudyPathScreen(controller: c),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      c.t('path.stage_label', <String, Object>{
                        'index': path.currentIndex + 1,
                        'count': path.stages.length,
                        'name': stageName(c, stage.kind),
                      }),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                    if (!stage.comingSoon) ...<Widget>[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value:
                              stage.total == 0 ? 0 : stage.done / stage.total,
                          minHeight: 4,
                          color: palette.accentIndigo,
                          backgroundColor: palette.hairline,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        c.t('path.progress', <String, Object>{
                          'done': stage.done,
                          'total': stage.total,
                        }),
                        style: TextStyle(
                            fontSize: 12, color: palette.inkSecondary),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Icon(
                          met
                              ? Icons.check_circle_rounded
                              : Icons.flag_outlined,
                          size: 16,
                          color: met
                              ? palette.strokeOverlayMatch
                              : palette.inkSecondary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _goalText(),
                            style: TextStyle(
                                fontSize: 13, color: palette.inkSecondary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.chevron_right_rounded, color: palette.inkSecondary),
            ],
          ),
        ),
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
    final c = controller;
    final palette = context.palette;
    return Material(
      color: palette.sheetSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: palette.accentIndigo),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          child: Row(
            children: <Widget>[
              Icon(Icons.menu_book_rounded,
                  size: 22, color: palette.accentIndigo),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      lesson.titleFor(c.uiLocale),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      c.t(lesson.kind == LessonKind.reading
                          ? 'home.reading_subtitle'
                          : 'home.lesson_subtitle'),
                      style:
                          TextStyle(fontSize: 14, color: palette.inkSecondary),
                    ),
                  ],
                ),
              ),
              Text(
                c.t('lesson.start'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: palette.accentIndigo,
                ),
              ),
            ],
          ),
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
        color: palette.sheetSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.accentIndigo.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.system_update_alt_rounded,
            size: 18,
            color: palette.accentIndigo,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              controller.t('update.available', <String, Object>{
                'version': version,
              }),
              style: TextStyle(fontSize: 13.5, color: palette.inkPrimary),
            ),
          ),
          if (onView != null)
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
