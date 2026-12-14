import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';

double _ratio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final id in ShirubeThemeId.values) {
    test('filled buttons keep WCAG AA text contrast in $id', () {
      final theme = ShirubeTheme.build(id);
      final style = theme.filledButtonTheme.style!;
      final background = style.backgroundColor!.resolve(<WidgetState>{})!;
      final foreground = style.foregroundColor!.resolve(<WidgetState>{})!;

      expect(_ratio(background, foreground), greaterThanOrEqualTo(4.5));
    });
  }
}
