import 'dart:io';

import 'package:shirube_core/shirube_core.dart';

/// The same JSON files the app loads from the shirube_core package assets.
StudyContent testContent() => StudyContent.parse(
      wordsJson: File('../core/${StudyContent.wordsAsset}').readAsStringSync(),
      grammarJson:
          File('../core/${StudyContent.grammarAsset}').readAsStringSync(),
    );
