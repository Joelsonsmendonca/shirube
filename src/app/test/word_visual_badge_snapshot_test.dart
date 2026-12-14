import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/word_visual_badge.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/recording_canvas.dart';
import 'support/test_content.dart';
import 'support/word_visual_slugs.dart';

const _fixturePath = 'test/fixtures/word_visual_badge.txt';
const _sizes = <double>[36, 74];

// Not in the switch, to pin the fallback emblem.
const _unknownSlug = 'zzz-unknown';

WordEntry _synthetic(String slug) => WordEntry(
      id: 'synthetic:$slug',
      language: 'ja',
      script: 'kana',
      text: slug,
      reading: slug,
      translations: const <String, String>{'en': 'x'},
    );

String _hex(Color c) => c.toARGB32().toRadixString(16).padLeft(8, '0');

String _describeBox(Container container) {
  final deco = container.decoration as BoxDecoration;
  final border = deco.border as Border;
  return 'box(color=${_hex(deco.color!)},shape=${deco.shape.name},'
      'radius=${describeValue(deco.borderRadius)},'
      'border=${_hex(border.top.color)}/${describeValue(border.top.width)})';
}

String _describe(WidgetTester tester) {
  final badge = find.byType(WordVisualBadge);
  final containers = tester
      .widgetList<Container>(
        find.descendant(of: badge, matching: find.byType(Container)),
      )
      .toList();
  final parts = <String>[
    for (final c in containers)
      '${_describeBox(c)}'
          'size=${describeValue(c.constraints?.maxWidth)}',
  ];
  for (final icon in tester.widgetList<Icon>(
    find.descendant(of: badge, matching: find.byType(Icon)),
  )) {
    parts.add('icon(codePoint=${icon.icon!.codePoint},'
        'family=${icon.icon!.fontFamily},color=${_hex(icon.color!)},'
        'size=${describeValue(icon.size)})');
  }
  for (final text in tester.widgetList<Text>(
    find.descendant(of: badge, matching: find.byType(Text)),
  )) {
    parts.add('text(data=${text.data},color=${_hex(text.style!.color!)},'
        'size=${describeValue(text.style!.fontSize)},'
        'weight=${text.style!.fontWeight})');
  }
  return parts.join(' ');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final words = <String, WordEntry>{
    for (final w in testContent().allWords) w.id: w,
    for (final slug in [...wordVisualSwitchSlugs, _unknownSlug])
      'synthetic:$slug': _synthetic(slug),
  };

  testWidgets('word badge visuals match the recorded snapshot', (tester) async {
    final lines = <String>[];
    final ids = words.keys.toList()..sort();
    for (final theme in ShirubeThemeId.values) {
      for (final size in _sizes) {
        for (final id in ids) {
          await tester.pumpWidget(
            MaterialApp(
              theme: ShirubeTheme.build(theme),
              home: Scaffold(
                body: Center(
                  child: WordVisualBadge(word: words[id]!, size: size),
                ),
              ),
            ),
          );
          lines.add('${theme.name} size=${size.toInt()} id=$id '
              '${_describe(tester)}');
        }
      }
    }
    lines.sort();

    expect(lines.length,
        ShirubeThemeId.values.length * _sizes.length * words.length);
    expectMatchesFixture(
      actual: '${lines.join('\n')}\n',
      fixturePath: _fixturePath,
      updateEnvVar: 'UPDATE_WORD_BADGE_SNAPSHOT',
    );
  });
}
