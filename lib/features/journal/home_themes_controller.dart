import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/device/device_store.dart';
import '../profile/account_models.dart';
import '../profile/account_repository.dart';
import '../themes/theme_models.dart';
import '../themes/theme_repository.dart';
import '../themes/theme_widgets.dart';

/// What the home screen needs for its themes card: the themes of the last
/// weeks, whether the AI may read them, and whether the question was closed.
/// Null overview and privacy until loaded; they stay null when they cannot be,
/// so there is no card then, rather than one that claims nothing returns.
class HomeThemesState {
  HomeThemesState({
    ThemeWindow? window,
    this.overview,
    this.privacy,
    this.askDismissed = true,
    this.allowing = false,
  }) : window = window ?? ThemeWindow(DateTime.now());

  final ThemeWindow window;
  final ThemeOverview? overview;
  final PrivacyPreferences? privacy;
  final bool askDismissed;

  /// Switching theme reading on is on its way.
  final bool allowing;

  HomeThemesState copyWith({
    ThemeWindow? window,
    ThemeOverview? overview,
    bool clearOverview = false,
    PrivacyPreferences? privacy,
    bool? askDismissed,
    bool? allowing,
  }) {
    return HomeThemesState(
      window: window ?? this.window,
      overview: clearOverview ? null : (overview ?? this.overview),
      privacy: privacy ?? this.privacy,
      askDismissed: askDismissed ?? this.askDismissed,
      allowing: allowing ?? this.allowing,
    );
  }
}

/// Dropped with the home screen, so the next person to sign in on this phone
/// never sees the last person's themes.
final homeThemesProvider =
    NotifierProvider.autoDispose<HomeThemesController, HomeThemesState>(
      HomeThemesController.new,
    );

class HomeThemesController extends Notifier<HomeThemesState> {
  Timer? _poll;

  @override
  HomeThemesState build() {
    ref.onDispose(() => _poll?.cancel());
    return HomeThemesState();
  }

  /// Themes are extra: any failure leaves the journal list as it is, and a
  /// failed reload keeps what was already shown.
  Future<void> load() async {
    final window = ThemeWindow(DateTime.now());
    ThemeOverview? overview;
    PrivacyPreferences? privacy;
    String? dismissed;
    try {
      overview = await ref
          .read(themeRepositoryProvider)
          .overview(from: window.start, to: window.today);
    } catch (_) {}
    try {
      privacy = await ref.read(accountRepositoryProvider).privacy();
    } catch (_) {}
    try {
      dismissed = await ref
          .read(deviceStoreProvider)
          .read(DeviceStore.themeAskKey);
    } catch (_) {}
    if (!ref.mounted) return;
    state = state.copyWith(
      window: window,
      overview: overview == null
          ? null
          : (overview.supported ? overview : null),
      clearOverview: overview != null && !overview.supported,
      privacy: privacy,
      askDismissed: dismissed != null,
    );
  }

  /// The server reads themes after it has answered, so look again for a while
  /// rather than leave the card as it was.
  void follow() {
    _poll?.cancel();
    if (!ref.mounted || state.privacy?.themeExtractionEnabled != true) return;
    var looks = 0;
    _poll = Timer.periodic(const Duration(seconds: 4), (timer) async {
      if (++looks >= 30) timer.cancel();
      await load();
      final overview = state.overview;
      // Only the 30 newest entries are read when themes are first allowed.
      if (overview != null &&
          overview.namesByJournal.length >=
              math.min(overview.journalCount, 30)) {
        timer.cancel();
      }
    });
  }

  /// Lets the AI read the themes. Returns the message to show.
  Future<String> allow() async {
    state = state.copyWith(allowing: true);
    try {
      final privacy = await ref
          .read(accountRepositoryProvider)
          .updatePrivacy(themeExtractionEnabled: true);
      if (!ref.mounted) return '';
      state = state.copyWith(privacy: privacy);
      await load();
      follow();
      return 'Diizinkan. Temanya muncul setelah tulisanmu selesai dibaca.';
    } on ApiException catch (error) {
      return error.userMessage;
    } finally {
      if (ref.mounted) state = state.copyWith(allowing: false);
    }
  }

  /// "Own topics" closes the question for good on this phone.
  Future<void> dismissAsk() async {
    await ref.read(deviceStoreProvider).write(DeviceStore.themeAskKey, '1');
    if (ref.mounted) state = state.copyWith(askDismissed: true);
  }
}
