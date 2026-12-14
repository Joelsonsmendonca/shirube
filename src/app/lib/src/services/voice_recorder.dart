import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:shirube_core/shirube_core.dart';

abstract interface class RecordingBackend {
  Future<bool> hasPermission();
  Future<void> start(String path);
  Future<String?> stop();
  Future<void> cancel();
  Future<void> dispose();
}

/// Records the learner's own voice to compare with the reference audio. The
/// clip is a temporary file that is never persisted, backed up or sent
/// anywhere: it is deleted as soon as it is replaced or discarded.
abstract interface class VoiceRecorder implements Listenable {
  bool get isRecording;
  bool get hasRecording;
  Future<void> start();
  Future<void> stop();
  Future<void> play();
  Future<void> discard();
}

class NoopVoiceRecorder extends ChangeNotifier implements VoiceRecorder {
  @override
  bool get isRecording => false;
  @override
  bool get hasRecording => false;
  @override
  Future<void> start() async {
    throw const DomainError('MIC_UNAVAILABLE');
  }

  @override
  Future<void> stop() async {
    throw const DomainError('MIC_NOT_RECORDING');
  }

  @override
  Future<void> play() async {
    throw const DomainError('MIC_NOT_RECORDING');
  }

  @override
  Future<void> discard() async {}
}

class DeviceVoiceRecorder extends ChangeNotifier implements VoiceRecorder {
  DeviceVoiceRecorder({
    required this.backend,
    required this.tempDirectory,
    required this.playFile,
    this.maxDuration = const Duration(seconds: 10),
  });

  factory DeviceVoiceRecorder.system() {
    final player = AudioPlayer();
    return DeviceVoiceRecorder(
      backend: _RecordPackageBackend(),
      tempDirectory: getTemporaryDirectory,
      playFile: (path) async {
        await player.stop();
        await player.play(DeviceFileSource(path));
      },
    );
  }

  final RecordingBackend backend;
  final Future<Directory> Function() tempDirectory;
  final Future<void> Function(String path) playFile;

  /// A recording left running by accident would keep the microphone open.
  final Duration maxDuration;

  Timer? _limit;
  String? _path;
  bool _recording = false;
  bool _ready = false;

  @override
  bool get isRecording => _recording;

  @override
  bool get hasRecording => _ready;

  @override
  Future<void> start() async {
    if (_recording) return;
    if (!await backend.hasPermission()) {
      throw const DomainError('MIC_PERMISSION_DENIED');
    }
    await _deleteFile();
    final dir = await tempDirectory();
    final path = '${dir.path}/shirube-voice-'
        '${DateTime.now().microsecondsSinceEpoch}.wav';
    try {
      await backend.start(path);
    } on Object {
      // The platform reports a missing or busy input device in many ways;
      // the learner only needs to know the microphone cannot be used.
      throw const DomainError('MIC_UNAVAILABLE');
    }
    _path = path;
    _recording = true;
    _ready = false;
    _limit = Timer(maxDuration, () => unawaited(_autoStop()));
    notifyListeners();
  }

  Future<void> _autoStop() async {
    if (_recording) await stop();
  }

  @override
  Future<void> stop() async {
    if (!_recording) throw const DomainError('MIC_NOT_RECORDING');
    _limit?.cancel();
    _recording = false;
    final saved = await backend.stop();
    _ready = saved != null;
    notifyListeners();
  }

  @override
  Future<void> play() async {
    final path = _path;
    if (!_ready || path == null) {
      throw const DomainError('MIC_NOT_RECORDING');
    }
    await playFile(path);
  }

  @override
  Future<void> discard() async {
    _limit?.cancel();
    if (_recording) {
      _recording = false;
      await backend.cancel();
    }
    _ready = false;
    await _deleteFile();
    notifyListeners();
  }

  Future<void> _deleteFile() async {
    final path = _path;
    _path = null;
    if (path == null) return;
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}

class _RecordPackageBackend implements RecordingBackend {
  final AudioRecorder _recorder = AudioRecorder();

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  // WAV is the one encoder every desktop and mobile backend supports.
  @override
  Future<void> start(String path) => _recorder.start(
        const RecordConfig(encoder: AudioEncoder.wav),
        path: path,
      );

  @override
  Future<String?> stop() => _recorder.stop();

  @override
  Future<void> cancel() => _recorder.cancel();

  @override
  Future<void> dispose() => _recorder.dispose();
}
