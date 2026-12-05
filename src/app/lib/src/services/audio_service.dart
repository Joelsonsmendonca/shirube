import 'package:audioplayers/audioplayers.dart';

abstract interface class AudioService {
  Future<bool> playKanaReading(String reading);
  Future<bool> playWordId(String wordId);
  Future<bool> playKanjiId(String kanjiId);
  Future<bool> playSentence(String audioId);
  Future<void> dispose();
}

class NoopAudioService implements AudioService {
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

  AudioPlayer _getOrCreatePlayer() => _player ??= AudioPlayer();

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
      await player.play(AssetSource(assetPath));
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
