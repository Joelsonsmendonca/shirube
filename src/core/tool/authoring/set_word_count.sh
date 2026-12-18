#!/usr/bin/env bash
# Moves the study word count pinned by tests from one number to another.
# Usage (from src): core/tool/authoring/set_word_count.sh 195 230
set -euo pipefail
from=$1 to=$2
sed -i "s/expect(content.words, hasLength($from));/expect(content.words, hasLength($to));/" core/test/study_content_test.dart app/test/study_content_loader_test.dart
