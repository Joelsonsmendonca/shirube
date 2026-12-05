import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

Matcher _domainError(String code) =>
    throwsA(isA<DomainError>().having((e) => e.code, 'code', code));

void main() {
  const id = 'PLxYz0123456789_-abc';
  const canonical = 'https://www.youtube.com/playlist?list=$id';

  test('accepts the usual ways a playlist link is shared', () {
    for (final raw in <String>[
      'https://www.youtube.com/playlist?list=$id',
      'https://youtube.com/playlist?list=$id&si=share123',
      'https://m.youtube.com/playlist?list=$id',
      'https://www.youtube.com/watch?v=dQw4w9WgXcQ&list=$id&index=3',
      'https://youtu.be/dQw4w9WgXcQ?list=$id',
      '  http://www.youtube.com/playlist?list=$id  ',
    ]) {
      expect(YouTubePlaylistLink.parse(raw).url, canonical, reason: raw);
    }
  });

  test('rejects links that are not a YouTube playlist', () {
    for (final raw in <String>[
      '',
      'not a link',
      'https://example.com/playlist?list=$id',
      'https://www.youtube.com.evil.com/playlist?list=$id',
      'javascript:alert(1)',
      'ftp://www.youtube.com/playlist?list=$id',
    ]) {
      expect(() => YouTubePlaylistLink.parse(raw),
          _domainError('PLAYLIST_INVALID_URL'),
          reason: raw);
    }
  });

  test('a single video without a playlist explains what is missing', () {
    for (final raw in <String>[
      'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      'https://www.youtube.com/playlist?list=bad id!',
      'https://www.youtube.com/playlist?list=',
    ]) {
      expect(() => YouTubePlaylistLink.parse(raw),
          _domainError('PLAYLIST_MISSING_LIST'),
          reason: raw);
    }
  });
}
