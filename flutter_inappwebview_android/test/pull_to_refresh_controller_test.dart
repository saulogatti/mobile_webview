import 'dart:ui';

import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pull_to_refresh/pull_to_refresh_controller.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/android_pigeon_mock.dart';

const _id = 'refresh-fixture';
const _target = 'com.pichillilorenzo/flutter_inappwebview_pull_to_refresh_$_id';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('setters send their values to the WebView target', () async {
    final mock = AndroidPigeonMock()
      ..onCommands([
        'setEnabled',
        'setRefreshing',
        'setColor',
        'setBackgroundColor',
        'setDistanceToTriggerSync',
        'setSlingshotDistance',
        'setSize',
      ]);
    final controller = AndroidPullToRefreshController(
      AndroidPullToRefreshControllerCreationParams(),
    )..init(_id);
    addTearDown(controller.dispose);

    await controller.setEnabled(true);
    await controller.beginRefreshing();
    await controller.endRefreshing();
    await controller.setColor(const Color(0xFF112233));
    await controller.setBackgroundColor(const Color(0xFF445566));
    await controller.setDistanceToTriggerSync(120);
    await controller.setSlingshotDistance(80);
    await controller.setIndicatorSize(PullToRefreshSize.LARGE);

    expect(mock.calls.every((c) => c.target == _target), isTrue);
    expect(mock.single('setEnabled').arguments, {'enabled': true});
    expect(
      mock.calls
          .where((c) => c.method == 'setRefreshing')
          .map((c) => c.arguments),
      [
        {'refreshing': true},
        {'refreshing': false},
      ],
    );
    expect(mock.single('setColor').arguments, {
      'color': const Color(0xFF112233).toHex(),
    });
    expect(mock.single('setBackgroundColor').arguments, {
      'color': const Color(0xFF445566).toHex(),
    });
    expect(mock.single('setDistanceToTriggerSync').arguments, {
      'distanceToTriggerSync': 120,
    });
    expect(mock.single('setSlingshotDistance').arguments, {
      'slingshotDistance': 80,
    });
    expect(mock.single('setSize').arguments, {
      'size': PullToRefreshSize.LARGE.toNativeValue(),
    });
  });

  test('getters read the Android answer, with defaults for null', () async {
    AndroidPigeonMock()
      ..onCommand('isEnabled', (_, _) => true)
      ..onCommand('isRefreshing')
      ..onCommand('getDefaultSlingshotDistance', (_, _) => 42);
    final controller = AndroidPullToRefreshController(
      AndroidPullToRefreshControllerCreationParams(),
    )..init(_id);
    addTearDown(controller.dispose);

    expect(await controller.isEnabled(), isTrue);
    expect(await controller.isRefreshing(), isFalse);
    expect(await controller.getDefaultSlingshotDistance(), 42);
  });

  test('onRefresh event reaches the callback', () async {
    final mock = AndroidPigeonMock();
    var refreshes = 0;
    final controller = AndroidPullToRefreshController(
      AndroidPullToRefreshControllerCreationParams(
        onRefresh: () => refreshes++,
      ),
    )..init(_id);
    addTearDown(controller.dispose);

    final reply = await mock.sendEvent('onRefresh', _target);

    expect(reply, [null]);
    expect(refreshes, 1);
  });
}
