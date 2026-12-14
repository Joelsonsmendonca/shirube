import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_app/src/screens/review_session_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/services/voice_recorder.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_app/src/theme/shirube_theme.dart';
import 'package:shirube_app/src/widgets/pronunciation_sheet.dart';
import 'package:shirube_core/shirube_core.dart';

import 'support/test_content.dart';

class _FakeRecorder extends ChangeNotifier implements VoiceRecorder {
  _FakeRecorder({this.denied = false});

  final bool denied;
  bool _recording = false;
  bool _ready = false;
  int played = 0;
  int discards = 0;

  @override
  bool get isRecording => _recording;
  @override
  bool get hasRecording => _ready;

  @override
  Future<void> start() async {
    if (denied) throw const DomainError('MIC_PERMISSION_DENIED');
    _recording = true;
    _ready = false;
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    _recording = false;
    _ready = true;
    notifyListeners();
  }

  @override
  Future<void> play() async => played++;

  @override
  Future<void> discard() async {
    discards++;
    _recording = false;
    _ready = false;
    notifyListeners();
  }
}

Future<AppController> _controller(VoiceRecorder recorder) async {
  final c = AppController(
    content: testContent(),
    store: MemoryLocalStore(),
    audio: NoopAudioService(),
    reminders: NoopReminderService(),
    vault: MemorySecureVault(),
    voiceRecorder: recorder,
    clock: () => DateTime(2026, 12, 5, 10),
  );
  await c.initialize();
  await c.completeOnboarding();
  addTearDown(c.dispose);
  return c;
}

Future<void> _openSheet(WidgetTester tester, AppController c) async {
  final item = c.catalog.items.first;
  await tester.pumpWidget(MaterialApp(
    theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => showPronunciationSheet(context, c, item),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('record, stop and play your own voice, then it is discarded',
      (tester) async {
    final recorder = _FakeRecorder();
    final c = await _controller(recorder);
    await _openSheet(tester, c);

    final play = find.byKey(const Key('pronunciation.play'));
    expect(tester.widget<OutlinedButton>(play).onPressed, isNull);

    await tester.tap(find.byKey(const Key('pronunciation.record')));
    await tester.pumpAndSettle();
    expect(find.text('Parar'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pronunciation.record')));
    await tester.pumpAndSettle();
    expect(tester.widget<OutlinedButton>(play).onPressed, isNotNull);

    await tester.tap(play);
    await tester.pumpAndSettle();
    expect(recorder.played, 1);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(recorder.discards, 1);
  });

  testWidgets('a denied microphone explains what to do instead of failing',
      (tester) async {
    final c = await _controller(_FakeRecorder(denied: true));
    await _openSheet(tester, c);

    await tester.tap(find.byKey(const Key('pronunciation.record')));
    await tester.pumpAndSettle();

    expect(
      find.text('Permita o acesso ao microfone nas configurações do sistema '
          'para gravar a sua voz.'),
      findsOneWidget,
    );
    expect(find.text('Gravar'), findsOneWidget);
  });

  testWidgets('a writing review offers the pronunciation practice',
      (tester) async {
    var now = DateTime(2026, 12, 1, 10);
    final c = AppController(
      content: testContent(),
      store: MemoryLocalStore(),
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      clock: () => now,
    );
    await c.initialize();
    await c.completeOnboarding();
    addTearDown(c.dispose);
    await c.recordReview(
      itemId: c.activeBatch.itemIds.first,
      rating: FsrsRating.good,
    );
    now = DateTime(2026, 12, 20, 10);

    await tester.pumpWidget(MaterialApp(
      theme: ShirubeTheme.build(ShirubeThemeId.sumiOled),
      home: ReviewSessionScreen(controller: c),
    ));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Treinar pronúncia'), findsOneWidget);
  });
}
