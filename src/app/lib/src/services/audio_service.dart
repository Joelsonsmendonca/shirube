import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:shirube_core/shirube_core.dart';

Future<AudioManifest> loadAudioManifest(AssetBundle bundle) async {
  final raw = await bundle.loadString('assets/audio/manifest.json');
  return AudioManifest.fromJson(jsonDecode(raw) as Map<String, Object?>);
}

abstract interface class AudioService {
  double get playbackRate;
  Future<void> setPlaybackRate(double rate);
  Future<bool> playKanaReading(String reading);
  Future<bool> playWordId(String wordId);
  Future<bool> playKanjiId(String kanjiId);
  Future<bool> playSentence(String audioId);
  Future<bool> narrate(String id);
  Future<void> stopNarration();
  Future<void> dispose();
}

class NoopAudioService implements AudioService {
  double _rate = 1.0;

  @override
  double get playbackRate => _rate;

  @override
  Future<void> setPlaybackRate(double rate) async {
    _rate = rate.clamp(0.5, 1.5).toDouble();
  }

  @override
  Future<bool> playKanaReading(String reading) async => true;

  @override
  Future<bool> playWordId(String wordId) async => true;

  @override
  Future<bool> playKanjiId(String kanjiId) async => true;

  @override
  Future<bool> playSentence(String audioId) async => true;

  @override
  Future<bool> narrate(String id) => playSentence(id);
  @override
  Future<void> stopNarration() async {}
  @override
  Future<void> dispose() async {}
}

class OfflineAudioService implements AudioService {
  OfflineAudioService(this._manifest);

  final AudioManifest _manifest;
  AudioPlayer? _player;
  double _rate = 1.0;

  AudioPlayer _getOrCreatePlayer() => _player ??= AudioPlayer();

  @override
  double get playbackRate => _rate;

  @override
  Future<void> setPlaybackRate(double rate) async {
    _rate = rate.clamp(0.5, 1.5).toDouble();
    try {
      await _player?.setPlaybackRate(_rate);
    } on Object {
      // Ignore backends that only accept playback rate once media is loaded.
    }
  }

  @override
  Future<bool> playKanaReading(String reading) async {
    return _playClip('kana_${reading.toLowerCase()}');
  }

  @override
  Future<bool> playWordId(String wordId) async {
    final slug = wordId.split(':').last.toLowerCase();
    return _playClip('word_$slug');
  }

  @override
  Future<bool> playKanjiId(String kanjiId) async {
    final slug = kanjiId.split(':').last.toLowerCase();
    return _playClip('kanji_$slug');
  }

  @override
  Future<bool> playSentence(String audioId) => _playClip('sentence_$audioId');

  AssetSource? _source(String key) {
    final path = _manifest.pathFor(key);
    return path == null ? null : AssetSource('audio/$path');
  }

  Future<bool> _playClip(String key) async {
    final source = _source(key);
    if (source == null) return false;
    try {
      final player = _getOrCreatePlayer();
      await player.stop();
      await player.setPlaybackRate(_rate);
      await player.play(source);
      if (_rate != 1.0) {
        await player.setPlaybackRate(_rate);
      }
      return true;
    } on Object {
      // Graceful degradation when a device lacks audio output or codec support.
      return false;
    }
  }

  @override
  Future<void> stopNarration() async {
    if (_cancel?.isCompleted == false) _cancel!.complete(false);
    _cancel = null;
    await _voice?.stop();
  }

  AudioPlayer? _voice;
  Completer<bool>? _cancel;

  @override
  Future<bool> narrate(String id) async {
    final source = _source('sentence_$id');
    if (source == null) return false;
    final voice = AudioPlayer();
    final done = Completer<bool>();
    _voice = voice;
    _cancel = done;
    final subscription = voice.onPlayerComplete.listen((_) {
      if (!done.isCompleted) done.complete(true);
    }, onError: (Object error) {
      if (!done.isCompleted) done.complete(false);
    });
    try {
      await voice.setSource(source);
      if (done.isCompleted) return false;
      await voice.setPlaybackRate(_rate);
      if (done.isCompleted) return false;
      await voice.resume();
      return await done.future
          .timeout(const Duration(minutes: 2), onTimeout: () => false);
    } on Exception {
      return false;
    } finally {
      if (identical(_voice, voice)) {
        _voice = null;
        _cancel = null;
      }
      await subscription.cancel();
      await voice.dispose();
    }
  }

  @override
  Future<void> dispose() async {
    await stopNarration();
    await _player?.dispose();
    _player = null;
  }
}
