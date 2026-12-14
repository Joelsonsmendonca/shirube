import 'package:material_ui/material_ui.dart';

import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import '../widgets/onboarding/onboarding_parts.dart';
import 'placement_quiz_screen.dart';

enum _Step { language, level, writing, reminder }

/// First-run flow: one decision per screen, each of them reversible later in
/// Settings, so skipping at any point leaves a working app.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _index = 0;
  bool _knowsHiragana = false;

  AppController get c => widget.controller;
  _Step get _step => _Step.values[_index];
  bool get _isLast => _index == _Step.values.length - 1;

  Future<void> _finish() async {
    try {
      await c.completeOnboarding();
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(c.t('reader.error'))));
      }
    }
  }

  Future<void> _next() async {
    if (_step == _Step.level && _knowsHiragana) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) =>
              PlacementQuizScreen(controller: c, script: 'hiragana'),
        ),
      );
      if (!mounted) return;
    }
    if (_isLast) {
      await _finish();
      return;
    }
    setState(() => _index++);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        backgroundColor: palette.canvasBackground,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    OnboardingTopBar(
                      step: _index,
                      total: _Step.values.length,
                      skipLabel: c.t('onboarding.skip'),
                      onSkip: _finish,
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(top: 28, bottom: 12),
                        child: switch (_step) {
                          _Step.language => _languageStep(palette),
                          _Step.level => _levelStep(palette),
                          _Step.writing => _writingStep(palette),
                          _Step.reminder => _reminderStep(palette),
                        },
                      ),
                    ),
                    Row(
                      children: <Widget>[
                        if (_index > 0)
                          TextButton(
                            onPressed: () => setState(() => _index--),
                            child: Text(c.t('onboarding.back')),
                          ),
                        const Spacer(),
                        // Flexible lets a long label such as "Começar a
                        // estudar" wrap instead of pushing past a 320px
                        // screen.
                        Flexible(
                          child: FilledButton(
                            key: const Key('onboarding-next'),
                            onPressed: _next,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(160, 52),
                            ),
                            child: Text(
                              c.t(_isLast
                                  ? 'onboarding.finish'
                                  : 'onboarding.next'),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(ShirubePalette palette, String key) => Text(
        c.t(key),
        style: TextStyle(
          fontSize: 27,
          height: 1.25,
          fontWeight: FontWeight.w600,
          color: palette.inkPrimary,
        ),
      );

  Widget _hint(ShirubePalette palette, String text) => Text(
        text,
        style:
            TextStyle(fontSize: 14.5, height: 1.5, color: palette.inkSecondary),
      );

  Widget _languageStep(ShirubePalette palette) {
    const options = <(String, String)>[
      ('pt-BR', 'Português'),
      ('en', 'English'),
      ('es', 'Español'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          c.t('onboarding.welcome'),
          style: TextStyle(
            fontFamily: 'NotoSerifJP',
            fontSize: 44,
            color: palette.hankoSeal,
          ),
        ),
        const SizedBox(height: 14),
        _title(palette, 'onboarding.language_title'),
        const SizedBox(height: 22),
        for (final (tag, name) in options) ...<Widget>[
          OnboardingChoiceTile(
            title: name,
            selected: c.uiLocale == tag,
            onTap: () => c.setLocale(tag),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 4),
        _hint(palette, c.t('onboarding.language_hint')),
      ],
    );
  }

  Widget _levelStep(ShirubePalette palette) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _title(palette, 'onboarding.level_title'),
          const SizedBox(height: 22),
          OnboardingChoiceTile(
            title: c.t('onboarding.level_zero'),
            subtitle: c.t('onboarding.level_zero_hint'),
            selected: !_knowsHiragana,
            onTap: () => setState(() => _knowsHiragana = false),
          ),
          const SizedBox(height: 10),
          OnboardingChoiceTile(
            title: c.t('onboarding.level_known'),
            subtitle: c.t('onboarding.level_known_hint'),
            selected: _knowsHiragana,
            onTap: () => setState(() => _knowsHiragana = true),
          ),
        ],
      );

  Widget _writingStep(ShirubePalette palette) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _title(palette, 'onboarding.write_title'),
          const SizedBox(height: 22),
          OnboardingInfoRow(
              icon: Icons.edit_outlined, text: c.t('onboarding.write_pen')),
          const SizedBox(height: 16),
          OnboardingInfoRow(
              icon: Icons.touch_app_outlined,
              text: c.t('onboarding.write_finger')),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(c.t('onboarding.write_left')),
            value: c.leftHanded,
            onChanged: c.setLeftHanded,
          ),
        ],
      );

  Widget _reminderStep(ShirubePalette palette) {
    final time = '${c.reminderHour.toString().padLeft(2, '0')}:'
        '${c.reminderMinute.toString().padLeft(2, '0')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _title(palette, 'onboarding.reminder_title'),
        const SizedBox(height: 12),
        _hint(palette, c.t('onboarding.reminder_body')),
        const SizedBox(height: 18),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(c.t('onboarding.reminder_enable')),
          value: c.reminderEnabled,
          onChanged: (enabled) => c.updateReminder(
            enabled: enabled,
            hour: c.reminderHour,
            minute: c.reminderMinute,
          ),
        ),
        if (c.reminderEnabled)
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime:
                      TimeOfDay(hour: c.reminderHour, minute: c.reminderMinute),
                );
                if (picked != null) {
                  await c.updateReminder(
                    enabled: true,
                    hour: picked.hour,
                    minute: picked.minute,
                  );
                }
              },
              icon: const Icon(Icons.schedule_rounded, size: 18),
              label: Text(c.t(
                  'onboarding.reminder_time', <String, Object>{'time': time})),
            ),
          ),
        if (c.reminderPermissionDenied) ...<Widget>[
          const SizedBox(height: 8),
          _hint(palette, c.t('reminder.permission_denied')),
        ],
        const SizedBox(height: 28),
        _hint(palette, c.t('onboarding.offline_note')),
      ],
    );
  }
}
