import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/festival_theme.dart';
import '../services/barom_api.dart';
import 'session_provider.dart';

/// none = greeting card open; card = greeting closed, style on;
/// all = festival style switched off (only the small icon shows, to switch it back on).
enum FestivalDismissed { none, card, all }

class FestivalState {
  final FestivalTheme? theme;
  final FestivalDismissed dismissed;

  const FestivalState({this.theme, this.dismissed = FestivalDismissed.all});

  bool get visible => theme != null && dismissed != FestivalDismissed.all;
}

String _prefsKey(FestivalTheme t) => 'festival_dismissed:${t.version}';

/// The festival running today for the signed-in user's company. Any failure
/// (module switched off, offline, older server) simply means no festival.
/// Checked at sign-in / app start and again each time the app comes back to
/// the foreground, so a failed first call or a festival that starts or ends
/// while the app is open is picked up.
class FestivalNotifier extends Notifier<FestivalState> {
  @override
  FestivalState build() {
    final signedIn = ref.watch(sessionProvider);
    if (signedIn) {
      _load();
      final lifecycle = AppLifecycleListener(onResume: _load);
      ref.onDispose(lifecycle.dispose);
    }
    return const FestivalState();
  }

  Future<void> _load() async {
    try {
      final res = await BaromApi().dio.get('/festival-themes/active');
      final data = (res.data as Map<String, dynamic>)['data'];
      if (data is! Map<String, dynamic>) {
        state = const FestivalState(); // none running (or it just ended)
        return;
      }
      final theme = FestivalTheme.fromJson(data);
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey(theme));
      state = FestivalState(
        theme: theme,
        dismissed: FestivalDismissed.values.firstWhere((d) => d.name == saved, orElse: () => FestivalDismissed.none),
      );
    } catch (_) {
      // No festival.
    }
  }

  /// The small icon: switches the festival style off, or back on (remembered).
  Future<void> toggleStyle() => dismiss(state.dismissed == FestivalDismissed.all ? FestivalDismissed.card : FestivalDismissed.all);

  /// Closes the card (style stays) or switches the style off, and remembers it on this phone.
  Future<void> dismiss(FestivalDismissed value) async {
    final theme = state.theme;
    if (theme == null) return;
    state = FestivalState(theme: theme, dismissed: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey(theme), value.name);
  }
}

final festivalProvider = NotifierProvider<FestivalNotifier, FestivalState>(FestivalNotifier.new);
