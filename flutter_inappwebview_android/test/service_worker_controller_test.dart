import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/service_worker_controller_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _hostPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.ServiceWorkerControllerHostApi';
const _eventChannel =
    'dev.flutter.pigeon.flutter_inappwebview_android.ServiceWorkerControllerFlutterApi.shouldInterceptRequest';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

List<Object?> _mock(String method, List<Object?> reply) {
  final received = <Object?>[];
  final channel = BasicMessageChannel<Object?>(
    '$_hostPrefix.$method',
    pigeon.ServiceWorkerControllerHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    received.add(message);
    return reply;
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
  return received;
}

/// Sends `shouldInterceptRequest` from the fake Android side and returns the
/// decoded Pigeon reply: `[value]` or `[code, message, details]`.
Future<List<Object?>?> _sendEvent(pigeon.ServiceWorkerRequest request) async {
  const codec = pigeon.ServiceWorkerControllerFlutterApi.pigeonChannelCodec;
  final completer = Completer<ByteData?>();
  _messenger.handlePlatformMessage(
    _eventChannel,
    codec.encodeMessage(<Object?>[request]),
    completer.complete,
  );
  final reply = await completer.future;
  return codec.decodeMessage(reply) as List<Object?>?;
}

pigeon.ServiceWorkerRequest _request() => pigeon.ServiceWorkerRequest(
  url: 'https://example.com/sw.js',
  headers: <String?, String?>{'accept': '*/*'},
  method: 'GET',
  hasGesture: true,
  isForMainFrame: false,
  isRedirect: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AndroidServiceWorkerController controller;

  setUp(() {
    controller = AndroidServiceWorkerController(
      AndroidServiceWorkerControllerCreationParams(
        const PlatformServiceWorkerControllerCreationParams(),
      ),
    );
    addTearDown(controller.dispose);
  });

  test('setServiceWorkerClient sends isNull and keeps the client', () async {
    final received = _mock('setServiceWorkerClient', <Object?>[true]);
    final client = ServiceWorkerClient();

    await controller.setServiceWorkerClient(client);
    expect(received.last, <Object?>[false]);
    expect(controller.serviceWorkerClient, same(client));

    await controller.setServiceWorkerClient(null);
    expect(received.last, <Object?>[true]);
    expect(controller.serviceWorkerClient, isNull);
  });

  test('getters return the native value', () async {
    _mock('getAllowContentAccess', <Object?>[true]);
    _mock('getAllowFileAccess', <Object?>[true]);
    _mock('getBlockNetworkLoads', <Object?>[true]);

    expect(await controller.getAllowContentAccess(), isTrue);
    expect(await controller.getAllowFileAccess(), isTrue);
    expect(await controller.getBlockNetworkLoads(), isTrue);
  });

  test('getCacheMode parses the native value and null', () async {
    _mock('getCacheMode', <Object?>[CacheMode.LOAD_NO_CACHE.toNativeValue()]);
    expect(await controller.getCacheMode(), CacheMode.LOAD_NO_CACHE);

    _mock('getCacheMode', <Object?>[null]);
    expect(await controller.getCacheMode(), isNull);
  });

  test('setters send their argument', () async {
    final allowContent = _mock('setAllowContentAccess', <Object?>[null]);
    final allowFile = _mock('setAllowFileAccess', <Object?>[null]);
    final block = _mock('setBlockNetworkLoads', <Object?>[null]);
    final cache = _mock('setCacheMode', <Object?>[null]);

    await controller.setAllowContentAccess(true);
    await controller.setAllowFileAccess(false);
    await controller.setBlockNetworkLoads(true);
    await controller.setCacheMode(CacheMode.LOAD_CACHE_ONLY);

    expect(allowContent.single, <Object?>[true]);
    expect(allowFile.single, <Object?>[false]);
    expect(block.single, <Object?>[true]);
    expect(cache.single, <Object?>[CacheMode.LOAD_CACHE_ONLY.toNativeValue()]);
  });

  test('native errors reach the caller as PlatformException', () async {
    _mock('getAllowFileAccess', <Object?>['error', 'boom', null]);

    await expectLater(
      controller.getAllowFileAccess(),
      throwsA(isA<PlatformException>().having((e) => e.code, 'code', 'error')),
    );
  });

  test('shouldInterceptRequest reaches the client and replies', () async {
    WebResourceRequest? seen;
    await _setClient(
      controller,
      ServiceWorkerClient(
        shouldInterceptRequest: (request) async {
          seen = request;
          return WebResourceResponse(
            contentType: 'text/javascript',
            contentEncoding: 'utf-8',
            data: Uint8List.fromList(<int>[1, 2, 3]),
            headers: <String, String>{'x': 'y'},
            statusCode: 200,
            reasonPhrase: 'OK',
          );
        },
      ),
    );

    final reply = await _sendEvent(_request());

    expect(seen!.url.toString(), 'https://example.com/sw.js');
    expect(seen!.headers, <String, String>{'accept': '*/*'});
    expect(seen!.method, 'GET');
    expect(seen!.hasGesture, isTrue);
    expect(seen!.isForMainFrame, isFalse);
    expect(seen!.isRedirect, isTrue);

    final response = reply!.single! as pigeon.ServiceWorkerResponse;
    expect(response.contentType, 'text/javascript');
    expect(response.contentEncoding, 'utf-8');
    expect(response.data, Uint8List.fromList(<int>[1, 2, 3]));
    expect(response.headers, <String?, String?>{'x': 'y'});
    expect(response.statusCode, 200);
    expect(response.reasonPhrase, 'OK');
  });

  test('shouldInterceptRequest replies null without a client', () async {
    final reply = await _sendEvent(_request());

    expect(reply, <Object?>[null]);
  });

  test('shouldInterceptRequest replies null when the client does', () async {
    await _setClient(
      controller,
      ServiceWorkerClient(shouldInterceptRequest: (request) async => null),
    );

    expect(await _sendEvent(_request()), <Object?>[null]);
  });
}

Future<void> _setClient(
  AndroidServiceWorkerController controller,
  ServiceWorkerClient client,
) async {
  _mock('setServiceWorkerClient', <Object?>[true]);
  await controller.setServiceWorkerClient(client);
}
