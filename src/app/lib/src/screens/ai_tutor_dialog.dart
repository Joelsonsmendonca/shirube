import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';

Future<void> showAiTutorDialog(
    BuildContext context, AppController c, String lessonId) async {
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
                child: Text(c.t('common.ok')),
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
                            currentLessonId: lessonId,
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
