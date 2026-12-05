import 'package:flutter/services.dart';
import 'package:shirube_core/shirube_core.dart';

/// The files ship inside the shirube_core package, so Flutter serves them
/// under its packages/ prefix rather than at the asset path itself.
Future<StudyContent> loadStudyContent(AssetBundle bundle) async =>
    StudyContent.parse(
      wordsJson: await bundle
          .loadString('packages/shirube_core/${StudyContent.wordsAsset}'),
      grammarJson: await bundle
          .loadString('packages/shirube_core/${StudyContent.grammarAsset}'),
    );
