import 'package:audioplayers/audioplayers.dart';

abstract interface class AudioService {
  double get playbackRate;
  Future<void> setPlaybackRate(double rate);
  Future<bool> playKanaReading(String reading);
  Future<bool> playWordId(String wordId);
  Future<bool> playKanjiId(String kanjiId);
  Future<bool> playSentence(String audioId);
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
  Future<void> dispose() async {
    await _player?.dispose();
    _player = null;
  }
}
