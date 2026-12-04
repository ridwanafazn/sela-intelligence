import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import 'app_lock.dart';

/// Dots and a number pad. Calls [onDone] with a full PIN, then clears itself.
class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.onDone, this.enabled = true});

  final ValueChanged<String> onDone;
  final bool enabled;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';

  void _press(String digit) {
    if (!widget.enabled || _pin.length >= pinLength) return;
    setState(() => _pin += digit);
    if (_pin.length == pinLength) {
      final pin = _pin;
      setState(() => _pin = '');
      widget.onDone(pin);
    }
  }

  void _erase() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  // No tooltips here: the lock screen sits above the app's Overlay.
  Widget _key(Widget child, VoidCallback? onTap, {String? label}) => Expanded(
    child: Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(height: 56, child: Center(child: child)),
      ),
    ),
  );

  Widget _digit(String value) => _key(
    Text(value, style: Theme.of(context).textTheme.headlineMedium),
    widget.enabled ? () => _press(value) : null,
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: '${_pin.length} dari $pinLength angka',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < pinLength; i++)
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _pin.length ? AppColors.primary : null,
                    border: Border.all(color: AppColors.primary, width: 2),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(children: [for (final value in row) _digit(value)]),
        Row(
          children: [
            const Expanded(child: SizedBox()),
            _digit('0'),
            _key(
              const Icon(AppIcons.backspace),
              widget.enabled ? _erase : null,
              label: 'Hapus angka',
            ),
          ],
        ),
      ],
    );
  }
}
