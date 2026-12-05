import 'package:flutter/services.dart';
import 'package:shirube_core/shirube_core.dart';
import 'package:url_launcher/url_launcher.dart';

class ExternalLinkService {
  /// External application on purpose: the YouTube app (or the browser) keeps
  /// the learner's account and history, which an in-app web view would not.
  Future<void> open(String url) async {
    final bool opened;
    try {
      opened =
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } on PlatformException {
      throw const DomainError('LINK_OPEN_FAILED');
    }
    if (!opened) throw const DomainError('LINK_OPEN_FAILED');
  }
}
