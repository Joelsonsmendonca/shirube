import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/app.dart';
import 'package:shirube_app/src/screens/home_screen.dart';
import 'package:shirube_app/src/services/ai_tutor_http_client.dart';
import 'package:shirube_app/src/services/audio_service.dart';
import 'package:shirube_app/src/services/external_link_service.dart';
import 'package:shirube_app/src/services/local_store.dart';
import 'package:shirube_app/src/services/notification_service.dart';
import 'package:shirube_app/src/state/app_controller.dart';
import 'package:shirube_core/shirube_core.dart';
import 'support/test_content.dart';

class _FakeLinks extends ExternalLinkService {
  final opened = <String>[];
  @override
  Future<void> open(String url) async => opened.add(url);
}

void main() {
  const id = 'PLxYz0123456789_-abc';
  late MemoryLocalStore store;
  late _FakeLinks links;

  setUp(() {
    store = MemoryLocalStore();
    links = _FakeLinks();
  });

  Future<AppController> launch() async {
    final c = AppController(
      content: testContent(),
      store: store,
      audio: NoopAudioService(),
      reminders: NoopReminderService(),
      vault: MemorySecureVault(),
      links: links,
      clock: () => DateTime(2026, 12, 5, 10),
    );
    await c.initialize();
    await c.completeOnboarding();
    return c;
  }

  test('a pinned playlist survives restarts and opens in canonical form',
      () async {
    final c = await launch();
    expect(c.playlistUrl, isNull);
    await c.setPlaylist('https://youtu.be/abc?list=$id&si=x');

    final again = await launch();
    expect(again.playlistUrl, 'https://www.youtube.com/playlist?list=$id');
    await again.openPlaylist();
    expect(links.opened, <String>['https://www.youtube.com/playlist?list=$id']);
  });

  test('an invalid link is refused and keeps the previous playlist', () async {
    final c = await launch();
    await c.setPlaylist('https://www.youtube.com/playlist?list=$id');
    await expectLater(
        c.setPlaylist('https://example.com'), throwsA(isA<DomainError>()));
    expect(c.playlistUrl, 'https://www.youtube.com/playlist?list=$id');
  });

  test('removing the playlist hides it after a restart', () async {
    final c = await launch();
    await c.setPlaylist('https://www.youtube.com/playlist?list=$id');
    await c.clearPlaylist();
    expect((await launch()).playlistUrl, isNull);
  });

  testWidgets('home shows the listen card only with a pinned playlist',
      (tester) async {
    final c = await launch();
    addTearDown(c.dispose);
    await tester.pumpWidget(ShirubeApp(controller: c));
    await tester.pumpAndSettle();
    expect(find.text('Ouvir japonês'), findsNothing);

    await c.setPlaylist('https://www.youtube.com/playlist?list=$id');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Ouvir japonês'), 200,
        scrollable: find
            .descendant(
                of: find.byType(HomeScreen), matching: find.byType(Scrollable))
            .first);
    await tester.tap(find.text('Ouvir japonês'));
    await tester.pumpAndSettle();
    expect(links.opened, <String>['https://www.youtube.com/playlist?list=$id']);
  });
}
