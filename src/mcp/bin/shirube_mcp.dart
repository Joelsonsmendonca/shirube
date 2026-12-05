import 'dart:io';

import 'package:dart_mcp/stdio.dart';
import 'package:shirube_mcp/shirube_mcp.dart';

const String _usage =
    'Usage: shirube-mcp [--db <path to shirube.db>] [--catalog <folder>]';

/// stdout carries the MCP protocol only; anything for a person goes to
/// stderr.
void main(List<String> args) {
  String? db;
  String? catalog;
  for (var i = 0; i < args.length; i++) {
    final value = i + 1 < args.length ? args[i + 1] : null;
    switch (args[i]) {
      case '--db' when value != null:
        db = value;
        i++;
      case '--catalog' when value != null:
        catalog = value;
        i++;
      case '--version':
        stderr.writeln('shirube-mcp $shirubeMcpVersion');
        exit(0);
      default:
        stderr.writeln(_usage);
        exit(64);
    }
  }
  final dbPath = db ?? defaultDbPath();
  if (dbPath == null) {
    stderr.writeln(_usage);
    exit(64);
  }
  ShirubeMcpServer(
    stdioChannel(input: stdin, output: stdout),
    dbPath: dbPath,
    catalogDir: catalog ?? findCatalogDir(),
  );
}
