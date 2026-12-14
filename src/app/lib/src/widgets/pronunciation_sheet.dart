import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';

Future<void> showPronunciationSheet(
  BuildContext context,
  AppController controller,
  StudyItem item,
) async {
  await showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => PronunciationSheet(controller: controller, item: item),
  );
  // The clip is only for comparing right now; nothing keeps it afterwards.
  await controller.voiceRecorder.discard();
}

class PronunciationSheet extends StatefulWidget {
  const PronunciationSheet({
    super.key,
    required this.controller,
    required this.item,
  });

  final AppController controller;
  final StudyItem item;

  @override
  State<PronunciationSheet> createState() => _PronunciationSheetState();
}

class _PronunciationSheetState extends State<PronunciationSheet> {
  String? _errorCode;

  AppController get _c => widget.controller;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _errorCode = null);
    try {
      await action();
    } on DomainError catch (err) {
      if (mounted) setState(() => _errorCode = err.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final recorder = _c.voiceRecorder;
    return ListenableBuilder(
      listenable: recorder,
      builder: (context, _) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              widget.item.symbol,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 64, color: palette.inkPrimary),
            ),
            Text(
              widget.item.reading,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: palette.inkSecondary),
            ),
            const SizedBox(height: 8),
            Text(
              _c.t('pronunciation.hint'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: palette.inkSecondary),
            ),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: () => _c.playItemAudio(widget.item),
                  icon: const Icon(Icons.volume_up_rounded, size: 18),
                  label: Text(_c.t('pronunciation.listen')),
                ),
                FilledButton.icon(
                  key: const Key('pronunciation.record'),
                  onPressed: () => _run(
                    recorder.isRecording ? recorder.stop : recorder.start,
                  ),
                  icon: Icon(
                    recorder.isRecording
                        ? Icons.stop_rounded
                        : Icons.mic_rounded,
                    size: 18,
                  ),
                  label: Text(
                    recorder.isRecording
                        ? _c.t('pronunciation.stop')
                        : _c.t('pronunciation.record'),
                  ),
                ),
                OutlinedButton.icon(
                  key: const Key('pronunciation.play'),
                  onPressed:
                      recorder.hasRecording ? () => _run(recorder.play) : null,
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: Text(_c.t('pronunciation.play_mine')),
                ),
              ],
            ),
            if (_errorCode != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                _c.errorText(_errorCode!),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: palette.hankoSeal),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
