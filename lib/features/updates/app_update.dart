import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// In-app updates for the sideloaded Android build. Releases are the GitHub
/// releases of the mobile repository; the newest one carries the APK and the
/// notes shown as "what's new".
const _repo = 'ridwanafazn/sela-intelligence';
const _packageName = 'com.ridwanafazn.sela';

/// Which release counts as newest. `latest` in real builds; a test build can
/// point at `tags/v1.5.0` to rehearse an update.
const _feed = String.fromEnvironment('UPDATE_FEED', defaultValue: 'latest');

const _channel = MethodChannel('sela/updates');

class AppBuild {
  const AppBuild({required this.version});

  final String version;
}

class ReleaseInfo {
  const ReleaseInfo({
    required this.version,
    required this.notes,
    this.apkUrl,
    this.apkSize,
    this.sha256,
  });

  /// Parses a GitHub release object. Returns null when it has no version tag.
  static ReleaseInfo? fromGitHub(Map<String, dynamic> json) {
    final tag = json['tag_name'];
    if (tag is! String || parseVersion(tag) == null) return null;
    Map<String, dynamic>? apk;
    for (final asset in (json['assets'] as List? ?? const [])) {
      if (asset is Map<String, dynamic> &&
          (asset['name'] as String? ?? '').toLowerCase().endsWith('.apk')) {
        apk = asset;
        break;
      }
    }
    final digest = apk?['digest'];
    return ReleaseInfo(
      version: tag.replaceFirst(RegExp('^v'), ''),
      notes: plainNotes(json['body'] as String? ?? ''),
      apkUrl: apk?['browser_download_url'] as String?,
      apkSize: apk?['size'] as int?,
      sha256: digest is String && digest.startsWith('sha256:')
          ? digest.substring(7).toLowerCase()
          : null,
    );
  }

  final String version;
  final String notes;
  final String? apkUrl;
  final int? apkSize;
  final String? sha256;
}

/// `v1.5.1` or `1.5.1+14` as numbers; null when it is not a version.
List<int>? parseVersion(String text) {
  final match = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)').firstMatch(text.trim());
  if (match == null) return null;
  return [for (var i = 1; i <= 3; i++) int.parse(match.group(i)!)];
}

/// True when [candidate] is a later version than [current].
bool isNewer(String candidate, String current) {
  final a = parseVersion(candidate), b = parseVersion(current);
  if (a == null || b == null) return false;
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return false;
}

/// Release notes are Markdown; the sheet shows them as plain lines.
String plainNotes(String markdown) {
  final lines = <String>[];
  for (var line in markdown.replaceAll('\r', '').split('\n')) {
    line = line
        .replaceFirst(RegExp(r'^#+\s*'), '')
        .replaceAll('**', '')
        .replaceAll('`', '')
        .replaceFirst(RegExp(r'^\s*[-*]\s+'), '• ')
        .trimRight();
    if (line.isEmpty && (lines.isEmpty || lines.last.isEmpty)) continue;
    lines.add(line);
  }
  while (lines.isNotEmpty && lines.last.isEmpty) {
    lines.removeLast();
  }
  return lines.join('\n');
}

/// The installed build, or null where in-app updates do not apply: web, iOS,
/// tests, and the SELA Coba prototype build.
final appBuildProvider = FutureProvider<AppBuild?>((ref) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
  try {
    final info = await _channel.invokeMapMethod<String, Object?>('info');
    if (info == null || info['packageName'] != _packageName) return null;
    return AppBuild(version: info['versionName'] as String);
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
});

/// The newest release, checked once per app run unless refreshed.
final latestReleaseProvider = FutureProvider<ReleaseInfo?>((ref) async {
  final build = await ref.watch(appBuildProvider.future);
  if (build == null) return null;
  return AppUpdater.fetch(_feed);
});

enum InstallStart { opened, needsPermission }

class AppUpdater {
  /// A plain client: never the API client, whose auth header must not reach
  /// GitHub.
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Accept': 'application/vnd.github+json'},
    ),
  );

  /// [which] is `latest` or `tags/v1.5.0`.
  static Future<ReleaseInfo?> fetch(String which) async {
    final response = await _dio.get<Map<String, dynamic>>(
      'https://api.github.com/repos/$_repo/releases/$which',
    );
    final data = response.data;
    return data == null ? null : ReleaseInfo.fromGitHub(data);
  }

  /// Notes for the version already installed.
  static Future<ReleaseInfo?> installed(String version) async {
    try {
      return await fetch('tags/v$version');
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  /// Hands the APK to the system installer. Android asks once whether SELA
  /// may install apps; until the user allows it, this opens that setting.
  static Future<InstallStart> install(String path) async {
    final allowed = await _channel.invokeMethod<bool>('canInstall') ?? false;
    if (!allowed) {
      await _channel.invokeMethod<void>('openInstallSettings');
      return InstallStart.needsPermission;
    }
    await _channel.invokeMethod<void>('install', {'path': path});
    return InstallStart.opened;
  }
}

enum DownloadPhase { running, verifying, ready, failed }

class UpdateDownload {
  const UpdateDownload({
    required this.version,
    required this.phase,
    this.progress,
    this.path,
    this.corrupt = false,
  });

  final String version;
  final DownloadPhase phase;

  /// 0 to 1, or null while the size is not known yet.
  final double? progress;
  final String? path;

  /// The file arrived but did not match the release checksum.
  final bool corrupt;
}

/// The update download, run by Android's DownloadManager so it carries on
/// while SELA is in the background or closed and resumes after a dropped
/// connection. This only watches it and checks the finished file.
final updateDownloadProvider =
    NotifierProvider<UpdateDownloader, UpdateDownload?>(UpdateDownloader.new);

class UpdateDownloader extends Notifier<UpdateDownload?> {
  Timer? _poll;
  String? _verified;

  @override
  UpdateDownload? build() {
    final lifecycle = AppLifecycleListener(onResume: refresh);
    ref.onDispose(() {
      _stopPolling();
      lifecycle.dispose();
    });
    // Pick up a download started in an earlier run.
    Future.microtask(refresh);
    return null;
  }

  Future<void> start(ReleaseInfo release) async {
    await _channel.invokeMethod<void>('download', {
      'url': release.apkUrl,
      'version': release.version,
      'sha256': release.sha256,
      'size': release.apkSize,
    });
    _verified = null;
    state = UpdateDownload(
      version: release.version,
      phase: DownloadPhase.running,
    );
    await refresh();
  }

  Future<void> cancel() async {
    _stopPolling();
    await _channel.invokeMethod<void>('cancel');
    state = null;
  }

  bool _refreshing = false;

  void _stopPolling() {
    _poll?.cancel();
    _poll = null;
  }

  /// Reads the download's state from Android, one read at a time.
  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await _refresh();
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _refresh() async {
    final build = await ref.read(appBuildProvider.future);
    if (build == null) return;
    final Map<String, Object?>? status;
    try {
      status = await _channel.invokeMapMethod<String, Object?>('status');
    } on PlatformException {
      return;
    }
    final version = status?['version'] as String?;
    // Nothing stored, or a download for a version that is already installed.
    if (status == null || version == null || !isNewer(version, build.version)) {
      if (status != null) await _channel.invokeMethod<void>('cancel');
      _stopPolling();
      state = null;
      return;
    }
    final path = status['path'] as String?;
    switch (status['status']) {
      case 'success':
        _stopPolling();
        if (_verified == path) {
          state = UpdateDownload(
            version: version,
            phase: DownloadPhase.ready,
            progress: 1,
            path: path,
          );
          return;
        }
        state = UpdateDownload(
          version: version,
          phase: DownloadPhase.verifying,
          progress: 1,
        );
        final ok = await _matches(
          path,
          status['size'] as int?,
          status['sha256'] as String?,
        );
        if (ok) {
          _verified = path;
          state = UpdateDownload(
            version: version,
            phase: DownloadPhase.ready,
            progress: 1,
            path: path,
          );
        } else {
          await _channel.invokeMethod<void>('cancel');
          state = UpdateDownload(
            version: version,
            phase: DownloadPhase.failed,
            corrupt: true,
          );
        }
      case 'failed':
      case 'missing':
        _stopPolling();
        await _channel.invokeMethod<void>('cancel');
        state = UpdateDownload(version: version, phase: DownloadPhase.failed);
      default:
        final done = status['done'] as int? ?? 0;
        final total = status['total'] as int? ?? -1;
        state = UpdateDownload(
          version: version,
          phase: DownloadPhase.running,
          progress: total > 0 ? (done / total).clamp(0.0, 1.0) : null,
        );
        _poll ??= Timer.periodic(
          const Duration(milliseconds: 700),
          (_) => refresh(),
        );
        return;
    }
  }

  static Future<bool> _matches(
    String? path,
    int? size,
    String? expected,
  ) async {
    if (path == null) return false;
    final file = File(path);
    if (!file.existsSync()) return false;
    if (size != null && size > 0 && file.lengthSync() != size) return false;
    if (expected == null || expected.isEmpty) return true;
    final actual = await Isolate.run(
      () async => (await sha256.bind(File(path).openRead()).first).toString(),
    );
    return actual == expected;
  }
}
