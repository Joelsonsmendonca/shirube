import '../errors/domain_error.dart';

/// A playlist the learner pinned. Stored and opened only in its canonical
/// form, so a pasted share link can never smuggle another host or scheme into
/// the URL the app launches.
class YouTubePlaylistLink {
  const YouTubePlaylistLink._(this.listId);

  static const Set<String> _hosts = <String>{
    'youtube.com',
    'www.youtube.com',
    'm.youtube.com',
    'youtu.be',
  };
  static final RegExp _listId = RegExp(r'^[A-Za-z0-9_-]{10,64}$');

  factory YouTubePlaylistLink.parse(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        !_hosts.contains(uri.host.toLowerCase())) {
      throw const DomainError('PLAYLIST_INVALID_URL');
    }
    final list = uri.queryParameters['list'];
    if (list == null || !_listId.hasMatch(list)) {
      throw const DomainError('PLAYLIST_MISSING_LIST');
    }
    return YouTubePlaylistLink._(list);
  }

  final String listId;

  String get url => 'https://www.youtube.com/playlist?list=$listId';
}
