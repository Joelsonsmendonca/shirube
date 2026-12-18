#!/usr/bin/env bash
# Moves the grammar lesson count pinned by tests from one number to another.
# Usage (from src): core/tool/authoring/set_lesson_count.sh 23 28
set -euo pipefail
from=$1 to=$2
sed -i "s/provides $from structured offline lessons/provides $to structured offline lessons/; s/expect(lessons.length, $from);/expect(lessons.length, $to);/; s/List<int>.generate($from, /List<int>.generate($to, /" core/test/catalog_test.dart
sed -i "s/expect(content.lessons, hasLength($from));/expect(content.lessons, hasLength($to));/" core/test/lesson_content_test.dart core/test/study_content_test.dart app/test/study_content_loader_test.dart
sed -i "s/expect(lessons, hasLength($from));/expect(lessons, hasLength($to));/" mcp/test/progress_report_test.dart
