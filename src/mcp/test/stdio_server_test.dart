import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shirube_core/shirube_core.dart';
import 'package:test/test.dart';

import 'support/app_db.dart';

/// Talks to the real program over stdio, the way Claude, Codex or
/// Antigravity do.
class _Session {
  _Session(this.process) {
    process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
          final message = jsonDecode(line) as Map<String, Object?>;
          _pending.remove(message['id'])?.complete(message);
        });
  }

  final Process process;
  final Map<Object?, Completer<Map<String, Object?>>> _pending =
      <Object?, Completer<Map<String, Object?>>>{};
  var _nextId = 1;

  Future<Map<String, Object?>> request(
    String method, [
    Map<String, Object?> params = const <String, Object?>{},
  ]) {
    final id = _nextId++;
    final completer = _pending[id] = Completer<Map<String, Object?>>();
    process.stdin.writeln(
      jsonEncode(<String, Object?>{
        'jsonrpc': '2.0',
        'id': id,
        'method': method,
        'params': params,
      }),
    );
    return completer.future.timeout(const Duration(seconds: 30));
  }

  void notify(String method) => process.stdin.writeln(
    jsonEncode(<String, Object?>{'jsonrpc': '2.0', 'method': method}),
  );

  Future<Map<String, Object?>> callTool(String name) async {
    final response = await request('tools/call', <String, Object?>{
      'name': name,
      'arguments': {},
    });
    return response['result']! as Map<String, Object?>;
  }
}

Future<_Session> _start(List<String> args) async {
  final process = await Process.start(Platform.resolvedExecutable, <String>[
    'run',
    'bin/shirube_mcp.dart',
    ...args,
  ]);
  addTearDown(process.kill);
  final session = _Session(process);
  final init = await session.request('initialize', <String, Object?>{
    'protocolVersion': '2025-06-18',
    'capabilities': <String, Object?>{},
    'clientInfo': <String, Object?>{'name': 'test', 'version': '1'},
  });
  expect(
    (init['result']! as Map<String, Object?>)['serverInfo'],
    containsPair('name', 'shirube-mcp'),
  );
  session.notify('notifications/initialized');
  return session;
}

Object? _payload(Map<String, Object?> result) => jsonDecode(
  ((result['content']! as List<Object?>).single!
          as Map<String, Object?>)['text']!
      as String,
);

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('shirube_mcp_e2e'));
  tearDown(() => dir.deleteSync(recursive: true));

  test(
    'lists five read-only tools and answers from the app database',
    () async {
      final today = CivilDate.fromLocalDateTime(DateTime.now()).toIsoDate();
      final db = createAppDb(
        dir,
        completedBatches: <String>['ja:hiragana:row_a'],
        reviews: <(String, int, String)>[
          ('ja:hiragana:ka', FsrsRating.good.value, today),
        ],
      );
      final session = await _start(<String>[
        '--db',
        db,
        '--catalog',
        '../core/assets/catalog',
      ]);

      final list = await session.request('tools/list');
      final tools =
          ((list['result']! as Map<String, Object?>)['tools']! as List<Object?>)
              .cast<Map<String, Object?>>();
      expect(tools.map((t) => t['name']), <String>[
        'get_study_path',
        'get_kana_progress',
        'get_reviews_today',
        'get_unlocked_content',
        'suggest_next_reading',
        'get_daily_goal',
      ]);
      for (final tool in tools) {
        expect(tool['annotations'], containsPair('readOnlyHint', true));
      }

      final path = await session.callTool('get_study_path');
      expect(path['isError'], isNot(true));
      expect(_payload(path), containsPair('currentStage', 'hiragana'));
      final reviews = await session.callTool('get_reviews_today');
      expect(_payload(reviews), containsPair('reviewedToday', 1));
    },
  );

  test('offers the daily lesson prompt built from the progress', () async {
    final db = createAppDb(
      dir,
      completedBatches: <String>['ja:hiragana:row_a'],
    );
    final session = await _start(<String>[
      '--db',
      db,
      '--catalog',
      '../core/assets/catalog',
    ]);
    final prompts = await session.request('prompts/list');
    final names =
        (((prompts['result']! as Map<String, Object?>)['prompts']!
                as List<Object?>)
            .cast<Map<String, Object?>>()
            .map((p) => p['name']));
    expect(names, <String>['daily_lesson']);
    final prompt = await session.request('prompts/get', <String, Object?>{
      'name': 'daily_lesson',
    });
    final text = jsonEncode(prompt['result']);
    expect(text, contains('get_study_path'));
    expect(text, contains('5'));
  });

  test('a missing database returns a clear tool error, not a crash', () async {
    final session = await _start(<String>[
      '--db',
      '${dir.path}/none.db',
      '--catalog',
      '../core/assets/catalog',
    ]);
    final result = await session.callTool('get_daily_goal');
    expect(result['isError'], isTrue);
    expect(_payload(result), <String, Object?>{
      'error': <String, Object?>{
        'code': 'MCP_DB_NOT_FOUND',
        'params': <String, Object?>{'action': 'OPEN_APP_ONCE'},
      },
    });
    final again = await session.callTool('get_study_path');
    expect(again['isError'], isTrue);
  });
}
