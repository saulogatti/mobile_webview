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
    test('routes an event to the handler registered for its target', () async {
      final mock = AndroidPigeonMock();
      const first = AndroidPigeonChannel('fixture/first');
      const second = AndroidPigeonChannel('fixture/second');
      final received = <String>[];
      first.setMethodCallHandler((call) async {
        received.add('first:${call.method}:${call.arguments}');
        return 'from-first';
      });
      second.setMethodCallHandler((call) async {
        received.add('second:${call.method}');
        return null;
      });
      addTearDown(() {
        first.setMethodCallHandler(null);
        second.setMethodCallHandler(null);
      });

      final reply = await mock.sendEvent('onExitFullscreen', 'fixture/first', {
        'k': 'v',
      });

      expect(reply, ['from-first']);
      expect(received, ['first:onExitFullscreen:{k: v}']);
    });

    test('an event for an unknown target answers "unimplemented"', () async {
      final mock = AndroidPigeonMock();
      const channel = AndroidPigeonChannel('fixture/registered');
      channel.setMethodCallHandler((call) async => null);
      addTearDown(() => channel.setMethodCallHandler(null));

      final reply = await mock.sendEvent('onExitFullscreen', 'fixture/other');

      expect(reply?.first, 'android-pigeon-unimplemented');
    });

    test(
      'a handler throwing MissingPluginException answers "unimplemented"',
      () async {
        final mock = AndroidPigeonMock();
        const channel = AndroidPigeonChannel('fixture/target');
        channel.setMethodCallHandler((call) async {
          throw MissingPluginException();
        });
        addTearDown(() => channel.setMethodCallHandler(null));

        final reply = await mock.sendEvent(
          'onExitFullscreen',
          'fixture/target',
        );

        expect(reply?.first, 'android-pigeon-unimplemented');
      },
    );

    test('removing the last handler stops answering events', () async {
      final mock = AndroidPigeonMock();
      const channel = AndroidPigeonChannel('fixture/target');
      channel.setMethodCallHandler((call) async => 'ok');
      expect(await mock.sendEvent('onExitFullscreen', 'fixture/target'), [
        'ok',
      ]);

      channel.setMethodCallHandler(null);

      expect(
        await mock.sendEvent('onExitFullscreen', 'fixture/target'),
        isNull,
      );
    });

    test(
      'a channel with the same name does not remove a newer handler',
      () async {
        final mock = AndroidPigeonMock();
        const stale = AndroidPigeonChannel('fixture/target');
        // A different instance with the same name, as after a widget rebuild.
        // ignore: prefer_const_constructors
        final current = AndroidPigeonChannel('fixture/target');
        stale.setMethodCallHandler((call) async => 'stale');
        current.setMethodCallHandler((call) async => 'current');
        addTearDown(() => current.setMethodCallHandler(null));

        stale.setMethodCallHandler(null);

        expect(await mock.sendEvent('onExitFullscreen', 'fixture/target'), [
          'current',
        ]);
      },
    );
  });
}
