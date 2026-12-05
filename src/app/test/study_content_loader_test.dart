import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shirube_app/src/services/study_content_loader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the bundled words and grammar load from the core package assets',
      () async {
    final content = await loadStudyContent(rootBundle);
    expect(content.words, hasLength(195));
    expect(content.lessons, hasLength(20));
  });
}
