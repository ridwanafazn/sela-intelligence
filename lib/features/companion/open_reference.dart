import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a reference in the browser. Only https links are followed.
final openReferenceProvider = Provider<Future<void> Function(String url)>((
  ref,
) {
  return (url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.scheme == 'https') {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  };
});
