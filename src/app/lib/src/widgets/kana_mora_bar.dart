import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';

/// Displays a Japanese word split into tappable kana morae (e.g. きょ + う).
/// Tapping any kana plays its individual offline audio clip and highlights the
/// tile briefly; non-audio marks such as っ or ー remain readable without errors.
class KanaMoraBar extends StatefulWidget {
  const KanaMoraBar({
    super.key,
    required this.controller,
    required this.wordText,
    this.fontSize = 26,
    this.showReadingSublabel = false,
    this.alignment = WrapAlignment.start,
  });

  final AppController controller;
  final String wordText;
  final double fontSize;
  final bool showReadingSublabel;
  final WrapAlignment alignment;

  @override
  State<KanaMoraBar> createState() => _KanaMoraBarState();
}

class _KanaMoraBarState extends State<KanaMoraBar> {
  int? _activeIndex;
  Timer? _clearTimer;

  @override
  void dispose() {
    _clearTimer?.cancel();
    super.dispose();
  }

  void _tapMora(int index, String mora, String? reading) {
    unawaited(HapticFeedback.selectionClick());
    if (reading != null) {
      unawaited(widget.controller.playKanaAudio(reading));
    }
    _clearTimer?.cancel();
    setState(() => _activeIndex = index);
    _clearTimer = Timer(const Duration(milliseconds: 550), () {
      if (mounted) setState(() => _activeIndex = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final morae = WordDrill.morae(widget.wordText);

    return Wrap(
      alignment: widget.alignment,
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (var i = 0; i < morae.length; i++)
          _MoraTile(
            mora: morae[i],
            reading: widget.controller.moraLookup.readingForMora(morae[i]),
            active: _activeIndex == i,
            fontSize: widget.fontSize,
            showReadingSublabel: widget.showReadingSublabel,
            palette: palette,
            onTap: () => _tapMora(
              i,
              morae[i],
              widget.controller.moraLookup.readingForMora(morae[i]),
            ),
          ),
      ],
    );
  }
}

class _MoraTile extends StatelessWidget {
  const _MoraTile({
    required this.mora,
    required this.reading,
    required this.active,
    required this.fontSize,
    required this.showReadingSublabel,
    required this.palette,
    required this.onTap,
  });

  final String mora;
  final String? reading;
  final bool active;
  final double fontSize;
  final bool showReadingSublabel;
  final ShirubePalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasAudio = reading != null;
    final borderColor = active
        ? palette.accentIndigo
        : hasAudio
            ? palette.hairline
            : palette.hairline.withValues(alpha: 0.45);
    final bgColor = active
        ? palette.accentIndigo.withValues(alpha: 0.14)
        : palette.elevatedSurface;

    return Semantics(
      button: hasAudio,
      label: hasAudio ? '$mora ($reading)' : mora,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: borderColor, width: active ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: hasAudio ? onTap : null,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: fontSize >= 32 ? 12 : 9,
              vertical: fontSize >= 32 ? 8 : 5,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  mora,
                  style: TextStyle(
                    fontFamily: 'NotoSerifJP',
                    fontSize: fontSize,
                    height: 1.15,
                    color: active ? palette.accentIndigo : palette.inkPrimary,
                  ),
                ),
                if (showReadingSublabel && reading != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    reading!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      color:
                          active ? palette.accentIndigo : palette.inkSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
