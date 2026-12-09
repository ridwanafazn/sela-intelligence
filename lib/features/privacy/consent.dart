import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../profile/account_models.dart';
import '../profile/account_repository.dart';

/// Must equal TERMS_VERSION and PRIVACY_VERSION on the server. Raising them
/// there asks everyone again.
const termsVersion = '2026-11-21';
const privacyVersion = '2026-11-21';

/// Decided 2026-12-09. The server field is still called `adult_confirmed`.
const minimumAge = 17;

bool consentCurrent(PrivacyPreferences preferences) =>
    preferences.adultConfirmed &&
    preferences.termsVersion == termsVersion &&
    preferences.privacyVersion == privacyVersion;

/// Stand-in text until a lawyer has reviewed the real one (B2 in
/// docs/release/checklist-sebelum-publik.md). Plain statements about what the
/// app does today. The last line no longer says "not reviewed by a lawyer":
/// that was the owner's decision on 2026-12-09, and the review stays on the
/// checklist for before a public launch.
const consentSummary = <String>[
  'Tulisanmu disimpan di server SELA dan terikat ke akunmu. Kamu bisa mengekspornya atau menghapus akunmu kapan saja.',
  'Companion, insight, dan memory memakai penyedia model AI di luar SELA. Teksmu dikirim ke sana hanya saat fitur itu dipakai, dan fitur itu tidak jalan sebelum kamu setuju.',
  'SELA bukan layanan medis, terapi, atau darurat. Kalau kamu dalam bahaya, hubungi layanan darurat setempat.',
  'Ini ringkasan sementara. Kalau isinya berubah, kamu akan diminta setuju lagi.',
];

/// Whether the signed-in account still has to agree. Null while unknown or when
/// the server cannot say, so nothing is shown on a guess.
final consentNeededProvider = FutureProvider.autoDispose<bool?>((ref) async {
  try {
    final preferences = await ref.read(accountRepositoryProvider).privacy();
    return !consentCurrent(preferences);
  } catch (_) {
    return null;
  }
});

/// Saves that the person is of age and agreed to the terms shown in the app.
/// Used by the dialog below and right after registering.
final saveConsentProvider =
    Provider.autoDispose<Future<PrivacyPreferences> Function()>(
      (ref) =>
          () => ref
              .read(accountRepositoryProvider)
              .acceptConsents(
                adultConfirmed: true,
                termsVersion: termsVersion,
                privacyVersion: privacyVersion,
              ),
    );

/// Asks for the age confirmation and the terms. Returns the saved preferences,
/// or null when the person backs out or saving fails (the message is shown).
Future<PrivacyPreferences?> askConsent(
  BuildContext context,
  WidgetRef ref,
) async {
  var agreed = false;
  String? localError;
  final accepted = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Sebelum memakai fitur AI'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final line in consentSummary) ...[
                Text(line),
                const SizedBox(height: 8),
              ],
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: agreed,
                onChanged: (value) =>
                    setDialogState(() => agreed = value ?? false),
                title: Text(
                  'Aku berusia $minimumAge tahun atau lebih dan setuju dengan '
                  'syarat dan kebijakan privasi di atas.',
                ),
              ),
              Text(
                'Versi syarat: $termsVersion\nVersi privasi: $privacyVersion',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              if (localError != null) ...[
                const SizedBox(height: 8),
                Text(
                  localError!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Nanti'),
          ),
          FilledButton(
            onPressed: () {
              if (!agreed) {
                setDialogState(
                  () => localError = 'Centang kotak di atas untuk melanjutkan.',
                );
                return;
              }
              Navigator.pop(context, true);
            },
            child: const Text('Setujui'),
          ),
        ],
      ),
    ),
  );
  if (accepted != true || !context.mounted) {
    return null;
  }
  try {
    final preferences = await ref.read(saveConsentProvider)();
    ref.invalidate(consentNeededProvider);
    return preferences;
  } on ApiException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.userMessage)));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak bisa menyimpan. Coba lagi.')),
      );
    }
  }
  return null;
}
