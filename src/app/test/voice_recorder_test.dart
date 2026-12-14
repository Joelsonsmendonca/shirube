import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/services/voice_recorder.dart';
import 'package:shirube_core/shirube_core.dart';

class _FakeBackend implements RecordingBackend {
  _FakeBackend({this.permission = true, this.failStart = false});

  final bool permission;
  final bool failStart;
  int starts = 0;
  int stops = 0;
  int cancels = 0;
  String? path;

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<void> start(String path) async {
    if (failStart) throw StateError('no input device');
    starts++;
    this.path = path;
    await File(path).writeAsBytes(<int>[1, 2, 3]);
  }

  @override
  Future<String?> stop() async {
    stops++;
    return path;
  }

  @override
  Future<void> cancel() async {
    cancels++;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  late Directory dir;
  late List<String> played;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('shirube-voice-test');
    played = <String>[];
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  DeviceVoiceRecorder build(_FakeBackend backend,
          {Duration max = const Duration(seconds: 10)}) =>
      DeviceVoiceRecorder(
        backend: backend,
        maxDuration: max,
        tempDirectory: () async => dir,
        playFile: (path) async => played.add(path),
      );

  test('recording needs the microphone permission', () async {
    final backend = _FakeBackend(permission: false);
    final recorder = build(backend);

    await expectLater(
      recorder.start(),
      throwsA(isA<DomainError>()
          .having((e) => e.code, 'code', 'MIC_PERMISSION_DENIED')),
    );
    expect(recorder.isRecording, isFalse);
    expect(backend.starts, 0);
  });

  test('a backend that cannot start is reported, not swallowed', () async {
    final recorder = build(_FakeBackend(failStart: true));

    await expectLater(
      recorder.start(),
      throwsA(
          isA<DomainError>().having((e) => e.code, 'code', 'MIC_UNAVAILABLE')),
    );
    expect(recorder.isRecording, isFalse);
    expect(recorder.hasRecording, isFalse);
  });

  test('start then stop leaves one recording ready to play', () async {
    final backend = _FakeBackend();
    final recorder = build(backend);

    await recorder.start();
    expect(recorder.isRecording, isTrue);
    await recorder.stop();

    expect(recorder.isRecording, isFalse);
    expect(recorder.hasRecording, isTrue);
    await recorder.play();
    expect(played, <String>[backend.path!]);
  });

  test('starting twice does not open the microphone twice', () async {
    final backend = _FakeBackend();
    final recorder = build(backend);

    await recorder.start();
    await recorder.start();

    expect(backend.starts, 1);
  });

  test('stopping or playing with nothing recorded is an explicit error',
      () async {
    final recorder = build(_FakeBackend());

    await expectLater(
      recorder.stop(),
      throwsA(isA<DomainError>()
          .having((e) => e.code, 'code', 'MIC_NOT_RECORDING')),
    );
    await expectLater(
      recorder.play(),
      throwsA(isA<DomainError>()
          .having((e) => e.code, 'code', 'MIC_NOT_RECORDING')),
    );
  });

  test('a forgotten recording stops itself at the time limit', () async {
    final backend = _FakeBackend();
    final recorder = build(backend, max: const Duration(milliseconds: 30));

    await recorder.start();
    await Future<void>.delayed(const Duration(milliseconds: 120));

    expect(recorder.isRecording, isFalse);
    expect(recorder.hasRecording, isTrue);
    expect(backend.stops, 1);
  });

  test('discarding deletes the audio file and forgets the recording', () async {
    final backend = _FakeBackend();
    final recorder = build(backend);
    await recorder.start();
    await recorder.stop();
    final path = backend.path!;
    expect(File(path).existsSync(), isTrue);

    await recorder.discard();

    expect(File(path).existsSync(), isFalse);
    expect(recorder.hasRecording, isFalse);
  });

  test('discarding while recording cancels instead of keeping the audio',
      () async {
    final backend = _FakeBackend();
    final recorder = build(backend);
    await recorder.start();

    await recorder.discard();

    expect(recorder.isRecording, isFalse);
    expect(recorder.hasRecording, isFalse);
    expect(backend.cancels, 1);
    expect(File(backend.path!).existsSync(), isFalse);
  });

  test('a new recording replaces and deletes the previous file', () async {
    final backend = _FakeBackend();
    final recorder = build(backend);
    await recorder.start();
    await recorder.stop();
    final first = backend.path!;

    await recorder.start();

    expect(File(first).existsSync(), isFalse);
  });

  test('listeners hear about the automatic stop', () async {
    final recorder =
        build(_FakeBackend(), max: const Duration(milliseconds: 30));
    var notified = 0;
    recorder.addListener(() => notified++);

    await recorder.start();
    final afterStart = notified;
    await Future<void>.delayed(const Duration(milliseconds: 120));

    expect(afterStart, 1);
    expect(notified, 2);
  });
}
