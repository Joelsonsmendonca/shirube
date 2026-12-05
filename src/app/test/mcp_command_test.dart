import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/services/mcp_command.dart';

void main() {
  test('Linux points at the mcp folder of the install', () {
    final seen = <String>[];
    final command = McpCommand.build(
      os: 'linux',
      executable: '/home/ana/shirube/shirube_app',
      dbPath: '/home/ana/.local/share/org.shirube.shirube_app/shirube.db',
      exists: (path) {
        seen.add(path);
        return true;
      },
    );
    expect(command,
        '"/home/ana/shirube/mcp/bin/shirube_mcp" --db "/home/ana/.local/share/org.shirube.shirube_app/shirube.db"');
    expect(seen, <String>['/home/ana/shirube/mcp/bin/shirube_mcp']);
  });

  test('Windows uses the .exe and backslashes', () {
    expect(
      McpCommand.build(
        os: 'windows',
        executable: r'C:\Program Files\Shirube\shirube_app.exe',
        dbPath:
            r'C:\Users\ana\AppData\Roaming\org.shirube\shirube_app\shirube.db',
        exists: (_) => true,
      ),
      r'"C:\Program Files\Shirube\mcp\bin\shirube_mcp.exe" --db "C:\Users\ana\AppData\Roaming\org.shirube\shirube_app\shirube.db"',
    );
  });

  test('macOS looks inside the app Resources folder', () {
    expect(
      McpCommand.build(
        os: 'macos',
        executable: '/Applications/Shirube.app/Contents/MacOS/shirube_app',
        dbPath: '/Users/ana/Library/Containers/x/shirube.db',
        exists: (_) => true,
      ),
      '"/Applications/Shirube.app/Contents/Resources/mcp/bin/shirube_mcp" --db "/Users/ana/Library/Containers/x/shirube.db"',
    );
  });

  test('no command on phones, without a database or without the program', () {
    expect(
        McpCommand.build(
            os: 'android',
            executable: '/x/app',
            dbPath: '/x/shirube.db',
            exists: (_) => true),
        isNull);
    expect(
        McpCommand.build(
            os: 'linux',
            executable: '/x/app',
            dbPath: null,
            exists: (_) => true),
        isNull);
    expect(
        McpCommand.build(
            os: 'linux',
            executable: '/x/app',
            dbPath: '/x/shirube.db',
            exists: (_) => false),
        isNull);
  });
}
