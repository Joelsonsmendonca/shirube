import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import 'confusable_pairs_screen.dart';
import 'kana_studio_screen.dart';
import 'review_session_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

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
    final batches =
        c.catalog.batches.where((b) => b.script == _selectedScript).toList();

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
            const SizedBox(height: 28),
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
                  const SizedBox(height: 6),
                  Text(
                    c.t('study.due_summary',
                        <String, Object>{'count': c.dueReviewCount}),
                    style: TextStyle(fontSize: 14, color: palette.inkSecondary),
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
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: <Widget>[
                      if (c.dueReviewCount > 0) ...<Widget>[
                        FilledButton.icon(
                          onPressed: () => _openReview(context),
                          icon: const Icon(Icons.replay_rounded, size: 18),
                          label: Text(
                            c.t('review.start_now',
                                <String, Object>{'count': c.dueReviewCount}),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _openBatch(context, activeBatch),
                          icon: const Icon(Icons.brush_rounded, size: 18),
                          label: Text(
                            c.batchProgress.completedBatchIds.isEmpty
                                ? c.t('study.start_session')
                                : c.t('study.continue_batch'),
                          ),
                        ),
                      ] else ...<Widget>[
                        FilledButton.icon(
                          onPressed: () => _openBatch(context, activeBatch),
                          icon: const Icon(Icons.brush_rounded, size: 18),
                          label: Text(
                            c.batchProgress.completedBatchIds.isEmpty
                                ? c.t('study.start_session')
                                : c.t('study.continue_batch'),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _openReview(context),
                          icon: const Icon(Icons.replay_rounded, size: 18),
                          label: Text(c.t('review.title')),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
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
                  ],
                  selected: <String>{_selectedScript},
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
            ...c.catalog.confusablePairs
                .where((g) => g.script == _selectedScript)
                .map((group) {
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
