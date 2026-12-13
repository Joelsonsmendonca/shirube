import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';
import '../state/app_controller.dart';

class SavedWordButton extends StatefulWidget {
  const SavedWordButton(this.controller, this.word,
      {super.key, this.readingId});
  final AppController controller;
  final WordEntry word;
  final String? readingId;
  @override
  State<SavedWordButton> createState() => _SavedWordButtonState();
}

class _SavedWordButtonState extends State<SavedWordButton> {
  bool busy = false;
  Future<void> _change() async {
    final c = widget.controller;
    setState(() => busy = true);
    try {
      if (widget.readingId == null) {
        await c.removeSavedWord(widget.word.id);
      } else {
        await c.saveWord(widget.word, sourceReadingId: widget.readingId);
      }
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(c.t('words.save_failed'))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (widget.readingId == null) {
      return IconButton(
          tooltip: c.t('words.remove_saved'),
          icon: const Icon(Icons.bookmark_remove_outlined),
          onPressed: busy ? null : _change);
    }
    final saved =
        c.savedWords.any((s) => s.wordId == widget.word.id && !s.removed);
    return TextButton.icon(
        onPressed: busy || saved ? null : _change,
        icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
        label: Text(c.t(saved ? 'words.saved_reading' : 'words.save_reading')));
  }
}
