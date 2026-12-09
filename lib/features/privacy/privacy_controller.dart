import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../journal/journal_revision.dart';
import '../profile/account_models.dart';
import '../profile/account_repository.dart';

/// The privacy screen: what the server has, and the choices the person is
/// editing before they save.
class PrivacyState {
  const PrivacyState({
    this.preferences,
    this.mode = 'journals_and_memories',
    this.memoryExtraction = true,
    this.themeExtraction,
    this.trackerContext,
    this.saving = false,
    this.error,
  });

  factory PrivacyState.fromServer(PrivacyPreferences preferences) {
    return PrivacyState(
      preferences: preferences,
      mode: preferences.aiContextMode,
      memoryExtraction: preferences.memoryExtractionEnabled,
      themeExtraction: preferences.themeExtractionEnabled,
      trackerContext: preferences.trackerContextEnabled,
    );
  }

  final PrivacyPreferences? preferences;
  final String mode;
  final bool memoryExtraction;

  /// Null on a server without themes, which hides the switch.
  final bool? themeExtraction;

  /// Null on a server without trackers, which hides the switch.
  final bool? trackerContext;
  final bool saving;

  /// Why the read failed; the screen shows it with a retry.
  final String? error;

  PrivacyState copyWith({
    PrivacyPreferences? preferences,
    String? mode,
    bool? memoryExtraction,
    bool? themeExtraction,
    bool? trackerContext,
    bool? saving,
  }) {
    return PrivacyState(
      preferences: preferences ?? this.preferences,
      mode: mode ?? this.mode,
      memoryExtraction: memoryExtraction ?? this.memoryExtraction,
      themeExtraction: themeExtraction ?? this.themeExtraction,
      trackerContext: trackerContext ?? this.trackerContext,
      saving: saving ?? this.saving,
      error: error,
    );
  }
}

/// Dropped with the screen, so the next person to sign in on this phone never
/// sees the last person's choices.
final privacyProvider =
    AsyncNotifierProvider.autoDispose<PrivacyController, PrivacyState>(
      PrivacyController.new,
    );

class PrivacyController extends AsyncNotifier<PrivacyState> {
  AccountRepository get _repo => ref.read(accountRepositoryProvider);

  @override
  Future<PrivacyState> build() async {
    try {
      return PrivacyState.fromServer(await _repo.privacy());
    } on ApiException catch (error) {
      return PrivacyState(error: error.userMessage);
    } catch (_) {
      return const PrivacyState(error: 'Tidak bisa memuat pengaturan privasi.');
    }
  }

  PrivacyState get _current => state.requireValue;

  /// The retry after a failed read.
  void reload() => ref.invalidateSelf();

  void setMode(String value) => _edit((s) => s.copyWith(mode: value));

  void setMemoryExtraction(bool value) =>
      _edit((s) => s.copyWith(memoryExtraction: value));

  void setThemeExtraction(bool value) =>
      _edit((s) => s.copyWith(themeExtraction: value));

  void setTrackerContext(bool value) =>
      _edit((s) => s.copyWith(trackerContext: value));

  void _edit(PrivacyState Function(PrivacyState) change) {
    if (state.hasValue) state = AsyncData(change(_current));
  }

  /// The person agreed to the terms in the dialog.
  void consentSaved(PrivacyPreferences preferences) =>
      _edit((s) => s.copyWith(preferences: preferences));

  /// Saves the choices. Returns the message to show, or null if a save is
  /// already on its way.
  Future<String?> save() async {
    if (!state.hasValue || _current.saving) return null;
    final now = _current;
    state = AsyncData(now.copyWith(saving: true));
    try {
      final preferences = await _repo.updatePrivacy(
        aiContextMode: now.mode,
        memoryExtractionEnabled: now.memoryExtraction,
        themeExtractionEnabled: now.themeExtraction,
        trackerContextEnabled: now.trackerContext,
      );
      if (!ref.mounted) return null;
      state = AsyncData(PrivacyState.fromServer(preferences));
      // The home card shows or hides its theme question from these.
      ref.read(journalRevisionProvider.notifier).bump();
      return 'Pengaturan privasi disimpan.';
    } on ApiException catch (error) {
      if (ref.mounted) state = AsyncData(_current.copyWith(saving: false));
      return error.userMessage;
    }
  }
}
