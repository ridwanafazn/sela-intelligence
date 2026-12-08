import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../shared/widgets/gradient_button.dart';
import 'app_update.dart';

/// Checks for a newer release, shows what is new, and installs it.
Future<void> showUpdateSheet(BuildContext context, AppBuild build) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    builder: (_) => _UpdateSheet(build: build),
  );
}

enum _Step { checking, failed, upToDate, available }

class _UpdateSheet extends ConsumerStatefulWidget {
  const _UpdateSheet({required this.build});

  final AppBuild build;

  @override
  ConsumerState<_UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends ConsumerState<_UpdateSheet> {
  var _step = _Step.checking;
  ReleaseInfo? _release;
  String? _note;
  bool _waitingForPermission = false;
  bool _foreground = true;

  /// The file this sheet already handed to the installer.
  String? _offered;
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: () => _foreground = false,
    onResume: () {
      _foreground = true;
      // Back from the "install unknown apps" setting: try again.
      final ready = ref.read(updateDownloadProvider);
      if (_waitingForPermission && ready?.path != null) _install(ready!.path!);
    },
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _check();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    setState(() {
      _step = _Step.checking;
      _note = null;
    });
    try {
      ref.invalidate(latestReleaseProvider);
      final latest = await ref.read(latestReleaseProvider.future);
      if (!mounted) return;
      if (latest != null &&
          latest.apkUrl != null &&
          isNewer(latest.version, widget.build.version)) {
        setState(() {
          _release = latest;
          _step = _Step.available;
        });
        return;
      }
      // Up to date: show what this version brought.
      final current = await AppUpdater.installed(widget.build.version);
      if (!mounted) return;
      setState(() {
        _release = current;
        _step = _Step.upToDate;
      });
    } catch (_) {
      if (mounted) setState(() => _step = _Step.failed);
    }
  }

  Future<void> _download() async {
    setState(() => _note = null);
    try {
      await ref.read(updateDownloadProvider.notifier).start(_release!);
    } catch (_) {
      if (mounted) {
        setState(() => _note = 'Unduhan tidak bisa dimulai. Coba lagi.');
      }
    }
  }

  Future<void> _install(String path) async {
    _offered = path;
    try {
      final start = await AppUpdater.install(path);
      if (!mounted) return;
      setState(() {
        _waitingForPermission = start == InstallStart.needsPermission;
        _note = _waitingForPermission
            ? 'Izinkan SELA memasang aplikasi, lalu kembali ke sini.'
            : 'Ketuk "Perbarui" di layar Android. Catatanmu tetap ada.';
      });
    } catch (_) {
      if (mounted) {
        setState(() => _note = 'Pemasang Android tidak terbuka. Coba lagi.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final release = _release;
    final download = ref.watch(updateDownloadProvider);
    // The download that belongs to the release on offer, if any.
    final mine =
        _step == _Step.available && download?.version == release?.version
        ? download
        : null;

    // A finished, checked download opens the installer while SELA is in view.
    ref.listen(updateDownloadProvider, (_, next) {
      final path = next?.path;
      if (next?.phase == DownloadPhase.ready &&
          path != null &&
          path != _offered &&
          _foreground &&
          _step == _Step.available) {
        _install(path);
      }
    });

    final String title;
    final String subtitle;
    switch (_step) {
      case _Step.checking:
        title = 'Memeriksa pembaruan';
        subtitle = 'Versi terpasang ${widget.build.version}';
      case _Step.failed:
        title = 'Belum bisa memeriksa';
        subtitle = 'Periksa koneksi internet, lalu coba lagi.';
      case _Step.upToDate:
        title = 'Kamu sudah memakai versi terbaru';
        subtitle = 'Versi ${widget.build.version}';
      case _Step.available:
        title = 'Versi ${release!.version} tersedia';
        subtitle =
            'Terpasang ${widget.build.version}'
            '${release.apkSize == null ? '' : ' · ${_megabytes(release.apkSize!)}'}';
    }

    final note =
        _note ??
        switch (mine?.phase) {
          DownloadPhase.running =>
            'Boleh tutup atau tinggalkan SELA. Unduhan tetap berjalan; '
                'progresnya ada di notifikasi.',
          DownloadPhase.verifying => 'Memeriksa file...',
          DownloadPhase.failed =>
            mine!.corrupt
                ? 'File yang terunduh rusak. Coba unduh lagi.'
                : 'Unduhan gagal. Periksa koneksi, lalu coba lagi.',
          _ => null,
        };

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.muted,
                ),
              ),
              if (_step == _Step.checking) ...[
                const SizedBox(height: 20),
                const LinearProgressIndicator(minHeight: 3),
                const SizedBox(height: 8),
              ],
              if (release != null &&
                  release.notes.isNotEmpty &&
                  (_step == _Step.upToDate || _step == _Step.available)) ...[
                const SizedBox(height: 16),
                Text(
                  _step == _Step.upToDate
                      ? 'Yang baru di versi ini'
                      : 'Yang baru',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Flexible(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SingleChildScrollView(
                      child: Text(
                        release.notes,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ),
              ],
              if (mine?.phase == DownloadPhase.running ||
                  mine?.phase == DownloadPhase.verifying) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(value: mine!.progress, minHeight: 4),
                const SizedBox(height: 6),
                Text(
                  mine.progress == null
                      ? 'Menunggu unduhan dimulai...'
                      : 'Mengunduh ${(mine.progress! * 100).round()}%',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ],
              if (note != null) ...[
                const SizedBox(height: 12),
                Text(
                  note,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ..._actions(mine),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _actions(UpdateDownload? mine) {
    switch (_step) {
      case _Step.checking:
        return const [];
      case _Step.failed:
        return [
          GradientButton(
            label: 'Coba lagi',
            icon: AppIcons.refresh,
            onPressed: _check,
          ),
        ];
      case _Step.upToDate:
        return [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ),
        ];
      case _Step.available:
        return switch (mine?.phase) {
          DownloadPhase.running || DownloadPhase.verifying => [
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  setState(() => _note = null);
                  ref.read(updateDownloadProvider.notifier).cancel();
                },
                child: const Text('Batalkan unduhan'),
              ),
            ),
          ],
          DownloadPhase.ready => [
            GradientButton(
              label: 'Pasang',
              icon: AppIcons.arrowUp,
              onPressed: () => _install(mine!.path!),
            ),
          ],
          _ => [
            GradientButton(
              label: mine?.phase == DownloadPhase.failed
                  ? 'Unduh lagi'
                  : 'Unduh dan pasang',
              icon: AppIcons.download,
              onPressed: _download,
            ),
          ],
        };
    }
  }
}

String _megabytes(int bytes) => '${(bytes / (1024 * 1024)).round()} MB';
