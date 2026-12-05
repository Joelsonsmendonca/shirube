import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';

class GrammarScreen extends StatefulWidget {
  const GrammarScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<GrammarScreen> createState() => _GrammarScreenState();
}

class _GrammarScreenState extends State<GrammarScreen> {
  final Map<String, String> _selectedAnswers = <String, String>{};

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: <Widget>[
            Text(
              c.t('study.grammar_title'),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: palette.inkPrimary,
              ),
            ),
            const SizedBox(height: 16),
            ...c.grammarStatuses.map((status) {
              final lesson = status.lesson;
              if (!status.unlocked) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Container(
                    decoration: BoxDecoration(
                      color: palette.sheetSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: palette.hairline),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 6),
                      leading: Icon(Icons.lock_outline_rounded,
                          color: palette.inkSecondary),
                      title: Text(
                        lesson.titleFor(c.uiLocale),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: palette.inkSecondary,
                        ),
                      ),
                      subtitle: Text(
                        c.t('grammar.locked_missing', <String, Object>{
                          'kana': status.missingKana.join(' '),
                        }),
                        style: TextStyle(
                            fontSize: 12, color: palette.inkSecondary),
                      ),
                    ),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Material(
                  color: palette.sheetSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: palette.hairline),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    tilePadding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                    childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                    title: Text(
                      lesson.titleFor(c.uiLocale),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                    leading: status.completed
                        ? Icon(Icons.check_circle_rounded,
                            color: palette.strokeOverlayMatch)
                        : null,
                    subtitle: Text(
                      status.completed
                          ? c.t('grammar.completed')
                          : lesson.level,
                      style:
                          TextStyle(fontSize: 12, color: palette.inkSecondary),
                    ),
                    children: <Widget>[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          lesson.steps
                              .map((step) => step.bodyFor(c.uiLocale))
                              .join('\n\n'),
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: palette.inkPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...lesson.examples.map((ex) {
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: palette.elevatedSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: palette.hairline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                ex.sentence,
                                style: TextStyle(
                                  fontFamily: 'NotoSerifJP',
                                  fontSize: 19,
                                  color: palette.inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                ex.translationFor(c.uiLocale),
                                style: TextStyle(
                                    fontSize: 14, color: palette.inkSecondary),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: ex.tokens.map((tok) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: palette.sheetSurface,
                                      borderRadius: BorderRadius.circular(6),
                                      border:
                                          Border.all(color: palette.hairline),
                                    ),
                                    child: Text(
                                      '${tok.surface} (${tok.glossFor(c.uiLocale)})',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: palette.inkPrimary,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      ...lesson.exercises
                          .whereType<ChooseExercise>()
                          .map((drill) {
                        final picked = _selectedAnswers[drill.srsItemId];
                        final isCorrect = picked == drill.answer;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              drill.promptFor(c.uiLocale),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: palette.inkPrimary,
                              ),
                            ),
                            if (drill.sentence case final sentence?)
                              Text(
                                sentence,
                                style: TextStyle(
                                  fontFamily: 'NotoSerifJP',
                                  fontSize: 18,
                                  color: palette.inkPrimary,
                                ),
                              ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: drill.options.map((opt) {
                                final selected = picked == opt;
                                return ChoiceChip(
                                  label: Text(opt),
                                  selected: selected,
                                  onSelected: (_) async {
                                    setState(() =>
                                        _selectedAnswers[drill.srsItemId] =
                                            opt);
                                    await c.recordReview(
                                      itemId: drill.srsItemId,
                                      rating: drill.isCorrect(opt)
                                          ? FsrsRating.good
                                          : FsrsRating.again,
                                    );
                                  },
                                );
                              }).toList(),
                            ),
                            if (picked != null) ...<Widget>[
                              const SizedBox(height: 6),
                              Text(
                                isCorrect
                                    ? c.t('study.grammar_correct')
                                    : c.t('study.grammar_retry'),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isCorrect
                                      ? palette.strokeOverlayMatch
                                      : palette.hankoSeal,
                                ),
                              ),
                            ],
                          ],
                        );
                      }),
                      // Opt-in BYOK AI Tutor stays completely hidden unless configured.
                      if (c.aiConfig.isEnabled) ...<Widget>[
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            onPressed: () => _openTutorDialog(context, lesson),
                            icon: const Icon(Icons.auto_awesome_rounded,
                                size: 16),
                            label: Text(c.t('ai.ask_tutor')),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _openTutorDialog(
      BuildContext context, GrammarLesson lesson) async {
    final c = widget.controller;
    final questionController = TextEditingController();
    AiTutorResponse? response;
    String? errorMessage;
    var loading = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(c.t('ai.ask_tutor')),
              content: SizedBox(
                width: 460,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TextField(
                      controller: questionController,
                      decoration: InputDecoration(
                        hintText: c.t('ai.question_hint'),
                        border: const OutlineInputBorder(),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    if (loading)
                      const Center(child: CircularProgressIndicator())
                    else if (errorMessage != null)
                      Text(errorMessage!,
                          style: TextStyle(color: context.palette.hankoSeal))
                    else if (response != null) ...<Widget>[
                      Text(response!.explanation),
                      const SizedBox(height: 8),
                      ...response!.examples.map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text('${e.targetText} — ${e.translation}'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('OK'),
                ),
                FilledButton(
                  onPressed: loading
                      ? null
                      : () async {
                          setDialogState(() {
                            loading = true;
                            errorMessage = null;
                          });
                          try {
                            final res = await c.askAiTutor(
                              question: questionController.text,
                              currentLessonId: lesson.id,
                            );
                            setDialogState(() {
                              response = res;
                              loading = false;
                            });
                          } on DomainError catch (err) {
                            setDialogState(() {
                              errorMessage = c.errorText(err.code);
                              loading = false;
                            });
                          }
                        },
                  child: Text(c.t('ai.send')),
                ),
              ],
            );
          },
        );
      },
    );
    questionController.dispose();
  }
}
