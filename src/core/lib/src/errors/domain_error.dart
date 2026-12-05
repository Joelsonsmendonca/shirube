import 'package:meta/meta.dart';

@immutable
class DomainError implements Exception {
  const DomainError(this.code, [this.params = const <String, Object?>{}]);

  /// Structured UPPER_SNAKE_CASE error code translated by the UI layer.
  final String code;
  final Map<String, Object?> params;

  @override
  String toString() =>
      params.isEmpty ? 'DomainError($code)' : 'DomainError($code, $params)';
}
