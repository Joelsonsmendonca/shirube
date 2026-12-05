import 'dart:io';

import 'package:path/path.dart' as p;

/// Where the app keeps its database (path_provider's application support
/// folder for the app's ids). The Settings line passes --db explicitly, so
/// this only helps a hand-written configuration.
String? defaultDbPath() {
  final env = Platform.environment;
  if (Platform.isLinux) {
    final home = env['HOME'];
    final data =
        env['XDG_DATA_HOME'] ??
        (home == null ? null : p.join(home, '.local', 'share'));
    return data == null
        ? null
        : p.join(data, 'org.shirube.shirube_app', 'shirube.db');
  }
  if (Platform.isWindows) {
    final appData = env['APPDATA'];
    return appData == null
        ? null
        : p.join(appData, 'org.shirube', 'shirube_app', 'shirube.db');
  }
  if (Platform.isMacOS) {
    final home = env['HOME'];
    // The app runs sandboxed, so its support folder sits in its container.
    return home == null
        ? null
        : p.join(
            home,
            'Library',
            'Containers',
            'org.shirube.shirubeApp',
            'Data',
            'Library',
            'Application Support',
            'org.shirube.shirubeApp',
            'shirube.db',
          );
  }
  return null;
}
