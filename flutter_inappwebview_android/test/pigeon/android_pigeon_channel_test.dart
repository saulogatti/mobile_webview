import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/src/pigeon/android_pigeon_channel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/android_pigeon_mock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AndroidPigeonChannel commands', () {
    // Every command moved to a typed HostApi (slice 4e1), so the adapter has
    // no Dart to Java command left.
    test('any command fails like a missing plugin', () async {
      const channel = AndroidPigeonChannel('fixture/target');

      await expectLater(
        channel.invokeMethod<void>('getScrollX', {'a': 1}),
        throwsA(isA<MissingPluginException>()),
      );
      await expectLater(
        channel.invokeMethod<void>('notACommand'),
        throwsA(isA<MissingPluginException>()),
      );
    });
  });

  group('AndroidPigeonChannel events', () {
    // Every event moved to a typed FlutterApi (slice 4e2), so `AndroidEvents`
    // has no event left: a registered handler is never called and no event
    // channel answers.
    test('a registered handler receives no event', () async {
      final mock = AndroidPigeonMock();
      const channel = AndroidPigeonChannel('fixture/target');
      var calls = 0;
      channel.setMethodCallHandler((call) async {
        calls++;
        return 'never';
      });
      addTearDown(() => channel.setMethodCallHandler(null));

      final reply = await mock.sendEvent('onHideContextMenu', 'fixture/target');

      expect(reply, isNull);
      expect(calls, 0);
    });

    test('registering and removing handlers is harmless', () {
      const first = AndroidPigeonChannel('fixture/first');
      const second = AndroidPigeonChannel('fixture/second');
      // ignore: prefer_const_constructors
      final newer = AndroidPigeonChannel('fixture/first');

      first.setMethodCallHandler((call) async => null);
      second.setMethodCallHandler((call) async => null);
      newer.setMethodCallHandler((call) async => null);
      first.setMethodCallHandler(null);
      newer.setMethodCallHandler(null);
      second.setMethodCallHandler(null);
    });
  });
}
