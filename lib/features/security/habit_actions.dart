import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_lock.dart';
import 'daily_reminder.dart';
import 'pin_pad.dart';

const _defaultTime = TimeOfDay(hour: 20, minute: 0);

void _say(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// Off: pick a time. On: change the time or turn it off.
Future<void> editDailyReminder(BuildContext context, WidgetRef ref) async {
  final current = ref.read(dailyReminderProvider).value;
  final reminder = ref.read(dailyReminderProvider.notifier);
  if (current != null) {
    final action = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Ubah jam'),
              onTap: () => Navigator.pop(context, 'change'),
            ),
            ListTile(
              title: const Text('Matikan pengingat'),
              onTap: () => Navigator.pop(context, 'off'),
            ),
          ],
        ),
      ),
    );
    if (action == 'off') await reminder.disable();
    if (action != 'change') return;
  }
  if (!context.mounted) return;
  final time = await showTimePicker(
    context: context,
    initialTime: current ?? _defaultTime,
    helpText: 'Ingatkan aku menulis jam',
  );
  if (time == null) return;
  final ok = await reminder.enable(time);
  if (!ok && context.mounted) {
    _say(context, 'Pengingat belum aktif. Periksa izin notifikasi di HP.');
  }
}

/// Off: choose a PIN twice. On: confirm the PIN to turn it off.
Future<void> editAppLock(BuildContext context, WidgetRef ref) async {
  final enabled = ref.read(appLockProvider).enabled;
  final done = await showDialog<bool>(
    context: context,
    builder: (context) => _PinDialog(turningOff: enabled),
  );
  if (done == true && context.mounted) {
    _say(
      context,
      enabled ? 'Kunci aplikasi dimatikan.' : 'Kunci aplikasi aktif.',
    );
  }
}

class _PinDialog extends ConsumerStatefulWidget {
  const _PinDialog({required this.turningOff});

  final bool turningOff;

  @override
  ConsumerState<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends ConsumerState<_PinDialog> {
  String? _first;
  String? _error;

  Future<void> _done(String pin) async {
    final lock = ref.read(appLockProvider.notifier);
    if (widget.turningOff) {
      if (await lock.disable(pin)) {
        if (mounted) Navigator.pop(context, true);
      } else if (mounted) {
        setState(
          () => _error = ref.read(appLockProvider).waitUntil == null
              ? 'PIN salah.'
              : 'Terlalu banyak percobaan. Tunggu 30 detik.',
        );
      }
    } else if (_first == null) {
      setState(() {
        _first = pin;
        _error = null;
      });
    } else if (_first == pin) {
      await lock.setPin(pin);
      if (mounted) Navigator.pop(context, true);
    } else {
      setState(() {
        _first = null;
        _error = 'PIN tidak sama. Ulangi dari awal.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(
        widget.turningOff
            ? 'Masukkan PIN untuk mematikan'
            : _first == null
            ? 'Buat PIN'
            : 'Ulangi PIN',
      ),
      content: SizedBox(
        width: 280,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null) ...[
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              PinPad(onDone: _done),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
      ],
    );
  }
}
