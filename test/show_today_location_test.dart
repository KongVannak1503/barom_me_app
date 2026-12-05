import 'package:barom_me_app/providers/show_today_location_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<ProviderContainer> start(Map<String, Object> saved) async {
    SharedPreferences.setMockInitialValues(saved);
    await ShowTodayLocationNotifier.init();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container;
  }

  test('the map shows by default', () async {
    final container = await start({});
    expect(container.read(showTodayLocationProvider), isTrue);
  });

  test('turned off: hidden from the first frame of the next start', () async {
    var container = await start({});
    await container.read(showTodayLocationProvider.notifier).set(false);
    expect(container.read(showTodayLocationProvider), isFalse);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(ShowTodayLocationNotifier.prefsKey), isFalse);

    // A new app start: read before the first frame, no flash of the map.
    container = await start({ShowTodayLocationNotifier.prefsKey: false});
    expect(container.read(showTodayLocationProvider), isFalse);
  });

  test('turned back on', () async {
    final container = await start({ShowTodayLocationNotifier.prefsKey: false});
    await container.read(showTodayLocationProvider.notifier).set(true);
    expect(container.read(showTodayLocationProvider), isTrue);
  });
}
