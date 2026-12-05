import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme/app_icons.dart';

final _helpWords = RegExp(
  r'darurat|bahaya|SEJIWA|ekstensi|\bIGD\b|krisis|emergency|danger|crisis|'
  r'lifeline',
  caseSensitive: false,
);

// Not part of a longer number such as 1.119 or 119.000.
final _emergencyNumber = RegExp(r'(?<![\d.,])(112|119|911|988)(?![.,]?\d)');

/// The emergency numbers to offer as call buttons under a reply that points to
/// help. The same digits in ordinary talk, such as a page count, get none.
List<String> crisisNumbers(String reply) {
  if (!_helpWords.hasMatch(reply)) return const [];
  return {for (final match in _emergencyNumber.allMatches(reply)) match[1]!}
      .toList();
}

/// Opens the phone's dialer with the number filled in. The person still has to
/// press call, so no call permission is needed.
final dialProvider = Provider<Future<bool> Function(String number)>(
  (ref) =>
      (number) => launchUrl(Uri(scheme: 'tel', path: number)),
);

class CrisisCallButtons extends ConsumerWidget {
  const CrisisCallButtons({super.key, required this.numbers});

  final List<String> numbers;

  Future<void> _dial(BuildContext context, WidgetRef ref, String number) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await ref.read(dialProvider)(number);
    } catch (_) {}
    if (!opened) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Telepon tidak bisa dibuka. Tekan $number di ponselmu.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final number in numbers)
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => _dial(context, ref, number),
            icon: const Icon(AppIcons.call, size: 18),
            label: Text('Telepon $number'),
          ),
      ],
    ),
  );
}
