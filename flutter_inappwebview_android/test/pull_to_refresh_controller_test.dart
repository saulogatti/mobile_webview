import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/pull_to_refresh_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_android/src/pull_to_refresh/pull_to_refresh_controller.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _id = 'refresh-fixture';
const _hostPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.PullToRefreshHostApi';
const _eventPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.PullToRefreshFlutterApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Fakes `PullToRefreshHostApi.<method>.<id>` and records its arguments.
void _mock(
  String method,
  List<(String, List<Object?>)> calls, {
  List<Object?> reply = const <Object?>[null],
}) {
  final channel = BasicMessageChannel<Object?>(
    '$_hostPrefix.$method.$_id',
    pigeon.PullToRefreshHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    calls.add((method, (message as List<Object?>?) ?? <Object?>[]));
    return reply;
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
}

/// Sends `PullToRefreshFlutterApi.onRefresh` as Java would.
Future<Object?> _sendOnRefresh() async {
  const codec = pigeon.PullToRefreshFlutterApi.pigeonChannelCodec;
  final reply = await _messenger.handlePlatformMessage(
    '$_eventPrefix.onRefresh.$_id',
    codec.encodeMessage(<Object?>[]),
    (_) {},
  );
  return reply == null ? null : codec.decodeMessage(reply);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AndroidPullToRefreshController newController({VoidCallback? onRefresh}) =>
      AndroidPullToRefreshController(
        AndroidPullToRefreshControllerCreationParams(onRefresh: onRefresh),
      )..init(_id);

  test('setters send their values to the WebView id', () async {
    final calls = <(String, List<Object?>)>[];
    for (final method in [
      'setEnabled',
      'setRefreshing',
      'setColor',
      'setBackgroundColor',
      'setDistanceToTriggerSync',
      'setSlingshotDistance',
      'setSize',
    ]) {
      _mock(method, calls);
    }
    final controller = newController();
    addTearDown(controller.dispose);

    await controller.setEnabled(true);
    await controller.beginRefreshing();
    await controller.endRefreshing();
    await controller.setColor(const Color(0xFF112233));
    await controller.setBackgroundColor(const Color(0xFF445566));
    await controller.setDistanceToTriggerSync(120);
    await controller.setSlingshotDistance(80);
    await controller.setIndicatorSize(PullToRefreshSize.LARGE);

    expect(calls.map((c) => c.$1), [
      'setEnabled',
      'setRefreshing',
      'setRefreshing',
      'setColor',
      'setBackgroundColor',
      'setDistanceToTriggerSync',
      'setSlingshotDistance',
      'setSize',
    ]);
    expect(calls[0].$2, [true]);
    expect(calls[1].$2, [true]);
    expect(calls[2].$2, [false]);
    expect(calls[3].$2, [const Color(0xFF112233).toHex()]);
    expect(calls[4].$2, [const Color(0xFF445566).toHex()]);
    expect(calls[5].$2, [120]);
    expect(calls[6].$2, [80]);
    expect(calls[7].$2, [PullToRefreshSize.LARGE.toNativeValue()]);
  });

  test('getters read the Android answer', () async {
    final calls = <(String, List<Object?>)>[];
    _mock('isEnabled', calls, reply: [true]);
    _mock('isRefreshing', calls, reply: [true]);
    _mock('getDefaultSlingshotDistance', calls, reply: [42]);
    final controller = newController();
    addTearDown(controller.dispose);

    expect(await controller.isEnabled(), isTrue);
    expect(await controller.isRefreshing(), isTrue);
    expect(await controller.getDefaultSlingshotDistance(), 42);
    expect(calls.every((c) => c.$2.isEmpty), isTrue);
  });

  test('a native error becomes a PlatformException', () async {
    final calls = <(String, List<Object?>)>[];
    _mock('setColor', calls, reply: ['error', 'bad color', null]);
    final controller = newController();
    addTearDown(controller.dispose);

    await expectLater(
      controller.setColor(const Color(0xFF000000)),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'bad color'),
      ),
    );
  });

  test(
    'before init the commands do nothing and getters use defaults',
    () async {
      final controller = AndroidPullToRefreshController(
        AndroidPullToRefreshControllerCreationParams(),
      );

      await controller.setEnabled(true);
      expect(await controller.isEnabled(), isFalse);
      expect(await controller.isRefreshing(), isFalse);
      expect(await controller.getDefaultSlingshotDistance(), 0);
    },
  );

  test('onRefresh event reaches the callback', () async {
    var refreshes = 0;
    final controller = newController(onRefresh: () => refreshes++);
    addTearDown(controller.dispose);

    final reply = await _sendOnRefresh();

    expect(reply, isEmpty);
    expect(refreshes, 1);
  });

  test('after dispose the controller stops answering events', () async {
    var refreshes = 0;
    final controller = newController(onRefresh: () => refreshes++);

    controller.dispose();

    final reply = await _sendOnRefresh();
    expect(reply, isNull);
    expect(refreshes, 0);
  });

  test('keep-alive dispose keeps receiving events', () async {
    var refreshes = 0;
    final controller = newController(onRefresh: () => refreshes++);
    addTearDown(
      () =>
          pigeon.PullToRefreshFlutterApi.setUp(null, messageChannelSuffix: _id),
    );

    controller.dispose(isKeepAlive: true);

    await _sendOnRefresh();
    expect(refreshes, 1);
  });
}
