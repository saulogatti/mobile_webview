import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/src/pigeon/android_pigeon_channel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/android_pigeon_mock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AndroidPigeonChannel commands', () {
    test('sends the channel name as target and the arguments map', () async {
      final mock = AndroidPigeonMock()..onCommand('canGoBack', (_, _) => true);
      const channel = AndroidPigeonChannel('fixture/target');

      final result = await channel.invokeMethod<bool>('canGoBack', {'a': 1});

      expect(result, isTrue);
      final call = mock.single('canGoBack');
      expect(call.target, 'fixture/target');
      expect(call.arguments, {'a': 1});
    });

    test('sends null arguments when none are given', () async {
      final mock = AndroidPigeonMock()..onCommand('clearCache');
      const channel = AndroidPigeonChannel('fixture/target');

      await channel.invokeMethod<void>('clearCache');

      expect(mock.single('clearCache').arguments, isNull);
    });

    test('an unknown method fails like a missing plugin', () async {
      const channel = AndroidPigeonChannel('fixture/target');

      await expectLater(
        channel.invokeMethod<void>('notACommand'),
        throwsA(isA<MissingPluginException>()),
      );
    });

    test('a command with no native handler fails like a missing plugin', () {
      const channel = AndroidPigeonChannel('fixture/target');

      expect(
        channel.invokeMethod<bool>('canGoForward'),
        throwsA(isA<MissingPluginException>()),
      );
    });

    test(
      'the adapter "unimplemented" error becomes MissingPluginException',
      () async {
        AndroidPigeonMock().onCommand(
          'canGoBack',
          (_, _) =>
              throw PlatformException(code: 'android-pigeon-unimplemented'),
        );
        const channel = AndroidPigeonChannel('fixture/target');

        await expectLater(
          channel.invokeMethod<bool>('canGoBack'),
          throwsA(isA<MissingPluginException>()),
        );
      },
    );

    test('other native errors keep code, message and details', () async {
      AndroidPigeonMock().onCommand(
        'canGoBack',
        (_, _) => throw PlatformException(
          code: 'boom',
          message: 'native failure',
          details: {'reason': 'fixture'},
        ),
      );
      const channel = AndroidPigeonChannel('fixture/target');

      await expectLater(
        channel.invokeMethod<bool>('canGoBack'),
        throwsA(
          isA<PlatformException>()
              .having((e) => e.code, 'code', 'boom')
              .having((e) => e.message, 'message', 'native failure')
              .having((e) => e.details, 'details', {'reason': 'fixture'}),
        ),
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
