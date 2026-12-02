import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/headless_in_app_webview_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _hostPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.HeadlessInAppWebViewHostApi';
const _managerPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.HeadlessInAppWebViewManagerHostApi';
const _eventPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.HeadlessInAppWebViewFlutterApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

typedef _Call = (String, List<Object?>);

/// Fakes `HeadlessInAppWebViewManagerHostApi.run` (no suffix).
void _mockRun(List<_Call> calls, {void Function()? onCall}) {
  final channel = BasicMessageChannel<Object?>(
    '$_managerPrefix.run',
    pigeon.HeadlessInAppWebViewManagerHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    calls.add(('run', (message as List<Object?>?) ?? <Object?>[]));
    onCall?.call();
    return <Object?>[null];
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
}

/// Fakes `HeadlessInAppWebViewHostApi.<method>.<id>`.
void _mock(
  String method,
  String id,
  List<_Call> calls, {
  List<Object?> reply = const <Object?>[null],
}) {
  final channel = BasicMessageChannel<Object?>(
    '$_hostPrefix.$method.$id',
    pigeon.HeadlessInAppWebViewHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    calls.add((method, (message as List<Object?>?) ?? <Object?>[]));
    return reply;
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
}

/// Sends `HeadlessInAppWebViewFlutterApi.onWebViewCreated` as Java would.
/// Returns false when no Dart handler answered.
Future<bool> _sendOnWebViewCreated(String id) async {
  const codec = pigeon.HeadlessInAppWebViewFlutterApi.pigeonChannelCodec;
  final reply = await _messenger.handlePlatformMessage(
    '$_eventPrefix.onWebViewCreated.$id',
    codec.encodeMessage(<Object?>[]),
    (_) {},
  );
  return reply != null && (codec.decodeMessage(reply) as List).isEmpty;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AndroidHeadlessInAppWebView newWebView({
    void Function(dynamic)? onWebViewCreated,
    Size initialSize = const Size(-1, -1),
  }) => AndroidHeadlessInAppWebView(
    AndroidHeadlessInAppWebViewCreationParams(
      initialSize: initialSize,
      initialUrlRequest: URLRequest(url: WebUri('https://example.com')),
      onWebViewCreated: onWebViewCreated,
    ),
  );

  test('run sends id and the creation map and marks it running', () async {
    final calls = <_Call>[];
    _mockRun(calls);
    final webView = newWebView(initialSize: const Size(300, 200));

    expect(webView.isRunning(), isFalse);
    await webView.run();

    expect(webView.isRunning(), isTrue);
    expect(calls, hasLength(1));
    final args = calls.single.$2;
    expect(args[0], webView.id);
    final params = args[1] as Map<Object?, Object?>;
    expect((params['initialUrlRequest'] as Map)['url'], 'https://example.com');
    expect(params['initialSize'], {'width': 300.0, 'height': 200.0});
    expect(params['windowId'], isNull);
    expect(params['initialUserScripts'], <Object?>[]);
    expect(params['contextMenu'], <Object?, Object?>{});
    expect(params.containsKey('initialSettings'), isTrue);
    expect(params.containsKey('pullToRefreshSettings'), isTrue);
  });

  test('onWebViewCreated is delivered even while run is in flight', () async {
    final created = <dynamic>[];
    late final AndroidHeadlessInAppWebView webView;
    Future<bool>? delivery;
    _mockRun(
      <_Call>[],
      onCall: () {
        // Java sends the event while it handles `run`.
        delivery = _sendOnWebViewCreated(webView.id);
      },
    );
    webView = newWebView(onWebViewCreated: created.add);

    await webView.run();

    expect(await delivery, isTrue);
    expect(created, hasLength(1));
    expect(created.single, same(webView.webViewController));
  });

  test('a second run call does nothing', () async {
    final calls = <_Call>[];
    _mockRun(calls);
    final webView = newWebView();

    await webView.run();
    await webView.run();

    expect(calls, hasLength(1));
  });

  test('setSize and getSize use the instance channels', () async {
    final runCalls = <_Call>[];
    _mockRun(runCalls);
    final webView = newWebView();
    final calls = <_Call>[];
    _mock('setSize', webView.id, calls);
    _mock(
      'getSize',
      webView.id,
      calls,
      reply: [pigeon.AndroidHeadlessSize(width: 120.5, height: 80)],
    );

    // Not running yet: both are no-ops.
    await webView.setSize(const Size(1, 2));
    expect(await webView.getSize(), isNull);
    expect(calls, isEmpty);

    await webView.run();
    await webView.setSize(const Size(640, 480));
    final size = await webView.getSize();

    expect(size, const Size(120.5, 80));
    expect(calls.map((c) => c.$1), ['setSize', 'getSize']);
    final sent = calls.first.$2.single as pigeon.AndroidHeadlessSize;
    expect(sent.width, 640);
    expect(sent.height, 480);
  });

  test('getSize returns null when native has no size', () async {
    _mockRun(<_Call>[]);
    final webView = newWebView();
    _mock('getSize', webView.id, <_Call>[]);

    await webView.run();

    expect(await webView.getSize(), isNull);
  });

  test('a native error becomes a PlatformException', () async {
    _mockRun(<_Call>[]);
    final webView = newWebView();
    _mock(
      'getSize',
      webView.id,
      <_Call>[],
      reply: ['error', 'native failure', 'trace'],
    );
    await webView.run();

    await expectLater(
      webView.getSize(),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'native failure'),
      ),
    );
  });

  test('dispose calls native, unregisters events and resets state', () async {
    _mockRun(<_Call>[]);
    final created = <dynamic>[];
    final webView = newWebView(onWebViewCreated: created.add);
    final calls = <_Call>[];
    _mock('dispose', webView.id, calls);
    _mock('setSize', webView.id, calls);

    // Disposing before run does nothing.
    await webView.dispose();
    expect(calls, isEmpty);

    await webView.run();
    await webView.dispose();

    expect(calls.map((c) => c.$1), ['dispose']);
    expect(webView.isRunning(), isFalse);
    expect(webView.webViewController, isNull);
    expect(await _sendOnWebViewCreated(webView.id), isFalse);
    expect(created, isEmpty);

    // Everything is a no-op after dispose.
    await webView.setSize(const Size(1, 1));
    expect(calls.map((c) => c.$1), ['dispose']);
  });
}
