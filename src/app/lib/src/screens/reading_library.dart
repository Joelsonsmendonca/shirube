import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import 'lesson_player_screen.dart';

class ReadingLibrary extends StatelessWidget {
  const ReadingLibrary({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final entries = c.readingStatuses;
    final levels = entries
        .map((entry) => entry.lesson.readingLevel ?? 1)
        .toSet()
        .toList()
      ..sort();

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1040),
        child: CustomScrollView(
          key: const ValueKey<String>('reading-library-grid'),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.t('lessons.reading_title'),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        color: context.palette.inkPrimary,
                      ),
                    ),
                    if (!c.hiraganaComplete)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          c.t('library.hint'),
                          style: TextStyle(
                            color: context.palette.inkSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            for (final level in levels) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    c.t(level == 1
                        ? 'library.section.first'
                        : 'library.section.readers'),
                    style: TextStyle(
                      color: context.palette.inkPrimary,
                      fontSize: 21,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.crossAxisExtent;
                    final columns = width >= 760
                        ? 3
                        : width >= 340
                            ? 2
                            : 1;
                    return SliverGrid.builder(
                      itemCount: entries
                          .where((entry) =>
                              (entry.lesson.readingLevel ?? 1) == level)
                          .length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        mainAxisExtent: switch (columns) {
                          1 => 294,
                          2 => 276,
                          _ => 310,
                        },
                      ),
                      itemBuilder: (context, index) {
                        final grouped = entries
                            .where((entry) =>
                                (entry.lesson.readingLevel ?? 1) == level)
                            .toList();
                        return _ReadingCard(
                          controller: c,
                          entry: grouped[index],
                        );
                      },
                    );
                  },
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}

class _ReadingCard extends StatelessWidget {
  const _ReadingCard({required this.controller, required this.entry});

  final AppController controller;
  final ReadingStatus entry;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    final lesson = entry.lesson;
    final firstScene = lesson.scenes.isEmpty ? null : lesson.scenes.first;
    final image = firstScene?.image;
    final scene = c.sceneFor(lesson);
    final summary = lesson.summaryFor(c.uiLocale);
    final readingAge = lesson.readingAgeFor(c.uiLocale);

    return Semantics(
      button: true,
      label: lesson.titleFor(c.uiLocale),
      child: Material(
        color: palette.sheetSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: palette.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => LessonPlayerScreen(
                controller: c,
                lesson: lesson,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (image != null)
                      Image.asset(
                        image,
                        fit: BoxFit.cover,
                        semanticLabel: firstScene?.altFor(c.uiLocale),
                      )
                    else
                      ColoredBox(
                        color: palette.canvasBackground,
                        child: Icon(
                          Icons.auto_stories_outlined,
                          size: 40,
                          color: palette.inkSecondary,
                        ),
                      ),
                    if (entry.completed)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: palette.sheetSurface.withValues(alpha: .94),
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              Icons.check,
                              size: 18,
                              color: palette.accentIndigo,
                              semanticLabel: c.t('grammar.completed'),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lesson.titleFor(c.uiLocale),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.inkPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (summary != null) ...[
                        const SizedBox(height: 5),
                        Expanded(
                          child: Text(
                            summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.inkSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ] else
                        const Spacer(),
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              spacing: 8,
                              children: [
                                if (readingAge != null)
                                  Text(
                                    readingAge,
                                    style: TextStyle(
                                      color: palette.inkSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                if (lesson.minutes case final minutes?)
                                  Text(
                                    c.t('library.minutes', {
                                      'minutes': minutes,
                                    }),
                                    style: TextStyle(
                                      color: palette.inkSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          if (!entry.completed && scene > 0)
                            Text(
                              c.t('library.resume', {'scene': scene + 1}),
                              style: TextStyle(
                                color: palette.accentIndigo,
                                fontSize: 12,
                              ),
                            ),
                          Icon(
                            Icons.arrow_forward,
                            size: 17,
                            color: palette.accentIndigo,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
