import 'dart:convert';

import 'package:meta/meta.dart';

import '../errors/domain_error.dart';

enum AiProviderKind {
  none,
  gemini,
  openaiCompatible,
  ollama,
}

/// Public (non-secret) configuration for the 100% optional BYOK AI Tutor.
/// The actual API key lives exclusively in OS SecureStore and is never held here.
@immutable
class AiTutorConfig {
  const AiTutorConfig({
    required this.provider,
    required this.endpointUrl,
    required this.model,
    required this.timeout,
    required this.hasStoredApiKey,
  });

  const AiTutorConfig.disabled()
      : provider = AiProviderKind.none,
        endpointUrl = '',
        model = '',
        timeout = const Duration(seconds: 15),
        hasStoredApiKey = false;

  final AiProviderKind provider;
  final String endpointUrl;
  final String model;
  final Duration timeout;
  final bool hasStoredApiKey;

  bool get isEnabled {
    if (provider == AiProviderKind.none || model.trim().isEmpty) {
      return false;
    }
    if (provider == AiProviderKind.ollama) {
      return endpointUrl.trim().isNotEmpty;
    }
    return endpointUrl.trim().isNotEmpty && hasStoredApiKey;
  }

  Map<String, Object?> toPublicJson() => <String, Object?>{
        'provider': provider.name,
        'endpointUrl': endpointUrl,
        'model': model,
        'timeoutMs': timeout.inMilliseconds,
        'hasStoredApiKey': hasStoredApiKey,
      };
}

@immutable
class AiTutorRequest {
  AiTutorRequest({
    required this.uiLocale,
    required this.targetLanguage,
    required this.userQuestion,
    this.lessonContext = '',
    required Set<String> knownSymbols,
    required List<String> weakItemIds,
    required this.currentLessonId,
  })  : knownSymbols = Set<String>.unmodifiable(knownSymbols),
        weakItemIds = List<String>.unmodifiable(weakItemIds);

  final String uiLocale;
  final String targetLanguage;
  final String userQuestion;
  final String lessonContext;
  final Set<String> knownSymbols;
  final List<String> weakItemIds;
  final String? currentLessonId;
}

class TutorContextBuilder {
  static const int _maxQuestionChars = 600;
  static const int _maxWeakItems = 15;
  static const int _maxLessonContextChars = 4000;

  /// Builds a zero-PII prompt context bounded strictly to learner study metadata.
  static AiTutorRequest buildQuestion({
    required String uiLocale,
    required String targetLanguage,
    required String userQuestion,
    String lessonContext = '',
    required Set<String> knownSymbols,
    required List<String> weakItemIds,
    String? currentLessonId,
  }) {
    final trimmed = userQuestion.trim();
    if (trimmed.isEmpty) {
      throw const DomainError('AI_EMPTY_QUESTION');
    }
    final boundedQuestion = trimmed.length > _maxQuestionChars
        ? trimmed.substring(0, _maxQuestionChars)
        : trimmed;

    return AiTutorRequest(
      uiLocale: uiLocale,
      targetLanguage: targetLanguage,
      userQuestion: boundedQuestion,
      lessonContext: lessonContext.length > _maxLessonContextChars
          ? lessonContext.substring(0, _maxLessonContextChars)
          : lessonContext,
      knownSymbols: knownSymbols,
      weakItemIds: weakItemIds.take(_maxWeakItems).toList(),
      currentLessonId: currentLessonId,
    );
  }
}

@immutable
class AiTutorExample {
  const AiTutorExample({
    required this.targetText,
    required this.translation,
  });

  final String targetText;
  final String translation;
}

@immutable
class AiTutorResponse {
  AiTutorResponse({
    required this.explanation,
    required List<AiTutorExample> examples,
  }) : examples = List<AiTutorExample>.unmodifiable(examples);

  static const Set<String> _allowedRootKeys = <String>{
    'explanation',
    'examples'
  };
  static const Set<String> _allowedExampleKeys = <String>{
    'targetText',
    'translation'
  };

  final String explanation;
  final List<AiTutorExample> examples;

  static AiTutorResponse parseJson(String rawJson) {
    final Object? parsed;
    try {
      parsed = jsonDecode(rawJson);
    } on FormatException {
      throw const DomainError('AI_RESPONSE_INVALID_JSON');
    }
    if (parsed is! Map<String, Object?>) {
      throw const DomainError('AI_RESPONSE_INVALID_JSON');
    }
    for (final key in parsed.keys) {
      if (!_allowedRootKeys.contains(key)) {
        throw DomainError(
            'AI_RESPONSE_UNKNOWN_FIELD', <String, Object?>{'field': key});
      }
    }

    final explanation = parsed['explanation'];
    final examplesRaw = parsed['examples'];
    if (explanation is! String ||
        explanation.trim().isEmpty ||
        examplesRaw is! List<Object?>) {
      throw const DomainError('AI_RESPONSE_INVALID_FIELD');
    }

    final examples = <AiTutorExample>[];
    for (final item in examplesRaw) {
      if (item is! Map<String, Object?>) {
        throw const DomainError('AI_RESPONSE_INVALID_FIELD');
      }
      for (final key in item.keys) {
        if (!_allowedExampleKeys.contains(key)) {
          throw DomainError('AI_RESPONSE_UNKNOWN_FIELD',
              <String, Object?>{'field': 'examples.$key'});
        }
      }
      final targetText = item['targetText'];
      final translation = item['translation'];
      if (targetText is! String ||
          targetText.trim().isEmpty ||
          translation is! String ||
          translation.trim().isEmpty) {
        throw const DomainError('AI_RESPONSE_INVALID_FIELD');
      }
      examples.add(
          AiTutorExample(targetText: targetText, translation: translation));
    }

    return AiTutorResponse(explanation: explanation, examples: examples);
  }
}

/// Platform-agnostic interface implemented by HTTP adapters in src/app.
abstract interface class AiTutorClient {
  Future<AiTutorResponse> ask(AiTutorRequest request);
}
