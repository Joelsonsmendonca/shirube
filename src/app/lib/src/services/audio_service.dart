import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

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
    return _playAsset('audio/kana_${reading.toLowerCase()}.mp3');
  }

  @override
  Future<bool> playWordId(String wordId) async {
    final slug = wordId.split(':').last.toLowerCase();
    return _playAsset('audio/word_$slug.mp3');
  }

  @override
  Future<bool> playKanjiId(String kanjiId) async {
    final slug = kanjiId.split(':').last.toLowerCase();
    return _playAsset('audio/kanji_$slug.mp3');
  }

  @override
  Future<bool> playSentence(String audioId) =>
      _playAsset('audio/sentence_$audioId.mp3');

  Future<bool> _playAsset(String assetPath) async {
    try {
      final player = _getOrCreatePlayer();
      await player.stop();
      await player.setPlaybackRate(_rate);
      await player.play(AssetSource(assetPath));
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
      await voice.setSource(AssetSource('audio/sentence_$id.mp3'));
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
