import 'package:material_ui/material_ui.dart';

import '../../theme/shirube_theme.dart';

class OnboardingTopBar extends StatelessWidget {
  const OnboardingTopBar({
    super.key,
    required this.step,
    required this.total,
    required this.skipLabel,
    required this.onSkip,
  });

  final int step;
  final int total;
  final String skipLabel;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: <Widget>[
        for (var i = 0; i < total; i++) ...<Widget>[
          Container(
            width: 28,
            height: 3,
            decoration: BoxDecoration(
              color: i <= step ? palette.accentIndigo : palette.hairline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 6),
        ],
        const Spacer(),
        TextButton(onPressed: onSkip, child: Text(skipLabel)),
      ],
    );
  }
}

class OnboardingChoiceTile extends StatelessWidget {
  const OnboardingChoiceTile({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: selected ? palette.elevatedSurface : null,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? palette.accentIndigo : palette.hairline,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.4,
                          color: palette.inkSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_rounded, color: palette.accentIndigo),
            ],
          ),
        ),
      ),
    );
  }
}

class OnboardingInfoRow extends StatelessWidget {
  const OnboardingInfoRow({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, color: palette.accentIndigo),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 15,
              height: 1.5,
              color: palette.inkPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
