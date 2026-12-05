import 'dart:io';

import 'package:shirube_core/shirube_core.dart';

StudyContent loadTestContent() => StudyContent.parse(
      wordsJson: File('assets/catalog/words.json').readAsStringSync(),
      grammarJson: File('assets/catalog/grammar.json').readAsStringSync(),
    );
