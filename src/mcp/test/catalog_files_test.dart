import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shirube_mcp/shirube_mcp.dart';
import 'package:test/test.dart';

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('shirube_layout'));
  tearDown(() => root.deleteSync(recursive: true));

  void catalogAt(String dir) {
    Directory(dir).createSync(recursive: true);
    File(p.join(dir, 'index.json')).writeAsStringSync('{}');
  }

  const tail = 'flutter_assets/packages/shirube_core/assets/catalog';
  final noScript = Uri.parse('data:,');

  test('finds the catalog in a Linux or Windows install', () {
    catalogAt(p.join(root.path, 'app', 'data', tail));
    expect(
      findCatalogDir(
        executable: p.join(root.path, 'app', 'mcp', 'bin', 'shirube_mcp'),
        script: noScript,
      ),
      p.join(root.path, 'app', 'data', tail),
    );
  });

  test('finds the catalog inside a macOS app', () {
    final contents = p.join(root.path, 'Shirube.app', 'Contents');
    catalogAt(
      p.join(contents, 'Frameworks', 'App.framework', 'Resources', tail),
    );
    expect(
      findCatalogDir(
        executable: p.join(contents, 'Resources', 'mcp', 'bin', 'shirube_mcp'),
        script: noScript,
      ),
      p.join(contents, 'Frameworks', 'App.framework', 'Resources', tail),
    );
  });

  test('returns null when no catalog is there', () {
    expect(
      findCatalogDir(
        executable: p.join(root.path, 'x', 'bin', 'shirube_mcp'),
        script: noScript,
      ),
      isNull,
    );
  });
}
