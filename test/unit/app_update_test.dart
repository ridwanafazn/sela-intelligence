import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sela/features/updates/app_update.dart';

void main() {
  test('reads a GitHub release: version, APK, size, and checksum', () {
    final json =
        jsonDecode(File('test/fixtures/github_release_latest.json').readAsStringSync())
            as Map<String, dynamic>;
    final release = ReleaseInfo.fromGitHub(json)!;
    expect(release.version, '1.5.0');
    expect(release.apkUrl, endsWith('/v1.5.0/SELA-1.5.0.apk'));
    expect(release.apkSize, 78248403);
    expect(release.sha256, hasLength(64));
    expect(release.notes, isNot(contains('**')));
    expect(release.notes, contains('• '));
  });

  test('a release without a version tag or APK is not offered', () {
    expect(ReleaseInfo.fromGitHub({'tag_name': 'nightly'}), isNull);
    final noApk = ReleaseInfo.fromGitHub({'tag_name': 'v2.0.0', 'assets': []})!;
    expect(noApk.apkUrl, isNull);
  });

  test('versions compare by number, not by text', () {
    expect(isNewer('1.5.1', '1.5.0'), isTrue);
    expect(isNewer('v1.10.0', '1.9.9'), isTrue);
    expect(isNewer('1.5.0', '1.5.0'), isFalse);
    expect(isNewer('1.4.9', '1.5.0'), isFalse);
    expect(isNewer('2.0.0', '1.5.0+13'), isTrue);
    expect(isNewer('garbage', '1.5.0'), isFalse);
  });

  test('notes lose Markdown marks but keep the list', () {
    expect(
      plainNotes('## Baru\r\n\r\n- **Ikon** baru\n* Bisa `update`\n\n\n'),
      'Baru\n\n• Ikon baru\n• Bisa update',
    );
  });
}
