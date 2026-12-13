import 'dart:async';
import 'dart:convert';

import 'package:dart_mcp/server.dart';
import 'package:shirube_core/shirube_core.dart';

import 'catalog_files.dart';
import 'learner_db.dart';
import 'progress_report.dart';

const String shirubeMcpVersion = '0.4.1';

/// Read-only: every call reads the database fresh, because the learner may
/// be studying in the app at the same time.
base class ShirubeMcpServer extends MCPServer
    with ToolsSupport, PromptsSupport {
  ShirubeMcpServer(
    super.channel, {
    required this.dbPath,
    required this.catalogDir,
    CivilDate Function()? today,
  }) : _today = today ?? (() => CivilDate.fromLocalDateTime(DateTime.now())),
       super.fromStreamChannel(
         implementation: Implementation(
           name: 'shirube-mcp',
           version: shirubeMcpVersion,
         ),
         instructions:
             "Read-only view of the learner's Shirube progress on this "
             'computer (Japanese: kana, words, grammar, kanji). Teach only '
             'with what the tools show the learner already knows, and reply '
             "in the learner's language (the locale in the tool results).",
       ) {
    _tool(
      'get_study_path',
      'Study path',
      'The five stages (hiragana, katakana, words, grammar, kanji), the '
          'current one and how far each is done.',
      (r) => r.studyPath(),
    );
    _tool(
      'get_kana_progress',
      'Learned and weakest kana',
      'Every kana and kanji learned, and the ten weakest (most forgotten '
          'first).',
      (r) => r.kana(),
    );
    _tool(
      'get_reviews_today',
      'Reviews today',
      'Reviews done today, reviews due now and the daily streak.',
      (r) => r.reviewsToday(),
    );
    _tool(
      'get_unlocked_content',
      'Unlocked words and lessons',
      'Words the learner can read and every grammar lesson with whether it '
          'is unlocked, completed, and which kana it still needs.',
      (r) => r.unlockedContent(),
    );
    _tool(
      'suggest_next_reading',
      'Next reading',
      'Suggest an unfinished story and list saved vocabulary.',
      (r) => r.readingSuggestions(),
    );
    _tool(
      'get_daily_goal',
      'Daily goal',
      "Today's goal: due reviews and new items to learn.",
      (r) => r.dailyGoal(),
    );
    addPrompt(
      Prompt(
        name: 'daily_lesson',
        title: 'Aula do dia',
        description:
            'A short lesson and 5 exercises using only what the '
            'learner already knows.',
      ),
      _dailyLesson,
    );
  }

  final String dbPath;
  final String? catalogDir;
  final CivilDate Function() _today;
  StudyContent? _content;

  void _tool(
    String name,
    String title,
    String description,
    Map<String, Object?> Function(ProgressReport report) build,
  ) {
    registerTool(
      Tool(
        name: name,
        title: title,
        description: description,
        inputSchema: Schema.object(properties: <String, Schema>{}),
        annotations: ToolAnnotations(
          readOnlyHint: true,
          idempotentHint: true,
          openWorldHint: false,
        ),
      ),
      (request) => _answer(build),
    );
  }

  CallToolResult _answer(
    Map<String, Object?> Function(ProgressReport report) build,
  ) {
    try {
      final report = ProgressReport(
        snapshot: LearnerDb(dbPath).read(),
        content: _loadContent(),
        today: _today(),
      );
      return CallToolResult(
        content: <Content>[TextContent(text: jsonEncode(build(report)))],
      );
    } on DomainError catch (e) {
      return CallToolResult(
        isError: true,
        content: <Content>[
          TextContent(
            text: jsonEncode(<String, Object?>{
              'error': <String, Object?>{'code': e.code, 'params': e.params},
            }),
          ),
        ],
      );
    }
  }

  StudyContent _loadContent() {
    final dir = catalogDir;
    if (dir == null) {
      throw const DomainError('MCP_CATALOG_NOT_FOUND');
    }
    return _content ??= loadCatalog(dir);
  }

  FutureOr<GetPromptResult> _dailyLesson(
    GetPromptRequest request,
  ) => GetPromptResult(
    description: 'Aula do dia',
    messages: <PromptMessage>[
      PromptMessage(
        role: Role.user,
        content: Content.text(
          text:
              'Give me my Shirube lesson of the day. First call '
              'get_study_path, get_kana_progress, get_unlocked_content and '
              'get_daily_goal. Then write a short explanation (a few '
              'sentences) of one point from my current stage or my '
              'weakest kana, followed by exactly 5 exercises. Use only '
              'kana, words and grammar the tools show I already know; '
              'never use kanji I have not learned. Give the answers at the '
              'end. Reply in the language of the meanings the tools return.',
        ),
      ),
    ],
  );
}
