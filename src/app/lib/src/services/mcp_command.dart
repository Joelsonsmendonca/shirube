import 'dart:io';

import 'package:path/path.dart' as p;

/// The line a learner pastes into an agent's MCP settings. Only the desktop
/// installers ship shirube-mcp, in an mcp/bin folder of the install.
class McpCommand {
  static String? build({
    required String os,
    required String executable,
    required String? dbPath,
    bool Function(String path) exists = _exists,
  }) {
    if (dbPath == null) return null;
    final path =
        p.Context(style: os == 'windows' ? p.Style.windows : p.Style.posix);
    final appDir = path.dirname(executable);
    final String program;
    switch (os) {
      case 'linux':
        program = path.join(appDir, 'mcp', 'bin', 'shirube_mcp');
      case 'windows':
        program = path.join(appDir, 'mcp', 'bin', 'shirube_mcp.exe');
      case 'macos':
        program = path.normalize(
            path.join(appDir, '..', 'Resources', 'mcp', 'bin', 'shirube_mcp'));
      default:
        return null;
    }
    // A build run from source has no shirube-mcp next to it.
    if (!exists(program)) return null;
    return '"$program" --db "$dbPath"';
  }

  static bool _exists(String path) => File(path).existsSync();
}
