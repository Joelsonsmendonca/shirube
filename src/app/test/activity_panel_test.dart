import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/study_path_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

Future<AppController> _controller(List<FsrsRating> todayRatings) async {
  final store = MemoryLocalStore();
  final today = CivilDate.fromLocalDateTime(DateTime.now());
  final itemId = JapaneseKanaCatalog.build().batches.first.itemIds.first;
  for (final rating in todayRatings) {
    await store.appendReview(ReviewEvent.create(
      itemId: itemId,
      rating: rating,
      localDate: today,
      recordedAtUtc: DateTime.now().toUtc(),
      deviceId: 'test',
    ));
  }
  final c = AppController(
    content: testContent(),
    store: store,
    audio: NoopAudioService(),
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
  );
  await c.initialize();
  addTearDown(c.dispose);
  return c;
}

Future<SemanticsHandle> _open(WidgetTester tester, AppController c) async {
  tester.view.physicalSize = const Size(412, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final semantics = tester.ensureSemantics();
  await tester.pumpWidget(MaterialApp(
    theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
    home: StudyPathScreen(controller: c),
  ));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Últimos 28 dias'));
  await tester.pumpAndSettle();
  return semantics;
}

void main() {
  testWidgets('the path screen shows the last four weeks and the totals',
      (tester) async {
    final c = await _controller(<FsrsRating>[
      FsrsRating.good,
      FsrsRating.good,
      FsrsRating.again,
      FsrsRating.easy,
    ]);
    final semantics = await _open(tester, c);

    expect(find.text('Dias estudados: 1'), findsOneWidget);
    expect(find.text('Revisões: 4'), findsOneWidget);
    expect(find.text('Lembrou: 75%'), findsOneWidget);
    expect(find.text('Revisões até agora: 4'), findsOneWidget);
    final todayIso = CivilDate.fromLocalDateTime(DateTime.now()).toIsoDate();
    expect(find.bySemanticsLabel('$todayIso: 4'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('with no reviews it says so instead of showing 0%',
      (tester) async {
    final c = await _controller(<FsrsRating>[]);
    final semantics = await _open(tester, c);

    expect(find.text('Ainda não há revisões neste período.'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
    semantics.dispose();
  });
}
