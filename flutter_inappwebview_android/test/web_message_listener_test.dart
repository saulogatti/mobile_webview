import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/web_message_listener_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _hostPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.WebMessageListenerHostApi';
const _eventPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.WebMessageListenerFlutterApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Fakes `WebMessageListenerHostApi.postMessage.<id>` and records its
/// arguments. Throwing a [PlatformException] from [reply] sends a Pigeon error.
void _mockPostMessage(
  String id,
  List<List<Object?>> calls, {
  Object? Function()? reply,
}) {
  final channel = BasicMessageChannel<Object?>(
    '$_hostPrefix.postMessage.$id',
    pigeon.WebMessageListenerHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    calls.add((message as List<Object?>?) ?? <Object?>[]);
    try {
      return <Object?>[reply?.call()];
    } on PlatformException catch (error) {
      return <Object?>[error.code, error.message, error.details];
    }
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
}

/// Sends `WebMessageListenerFlutterApi.onPostMessage` as Java would.
Future<Object?> _sendOnPostMessage(
  String id,
  pigeon.WebMessageListenerMessage? message,
  String? sourceOrigin,
  bool isMainFrame,
) async {
  const codec = pigeon.WebMessageListenerFlutterApi.pigeonChannelCodec;
  final reply = await _messenger.handlePlatformMessage(
    '$_eventPrefix.onPostMessage.$id',
    codec.encodeMessage(<Object?>[message, sourceOrigin, isMainFrame]),
    (_) {},
  );
  return reply == null ? null : codec.decodeMessage(reply);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AndroidWebMessageListener newListener({
    OnPostMessageCallback? onPostMessage,
  }) {
    final listener = AndroidWebMessageListener(
      PlatformWebMessageListenerCreationParams(
        jsObjectName: 'bridge',
        allowedOriginRules: {'*'},
        onPostMessage: onPostMessage,
      ),
    );
    addTearDown(listener.dispose);
    return listener;
  }

  String idOf(AndroidWebMessageListener listener) =>
      listener.toMap()['id'] as String;

  test('onPostMessage reaches the callback with a reply proxy', () async {
    final received =
        <(WebMessage?, WebUri?, bool, PlatformJavaScriptReplyProxy)>[];
    final listener = newListener(
      onPostMessage: (message, sourceOrigin, isMainFrame, replyProxy) =>
          received.add((message, sourceOrigin, isMainFrame, replyProxy)),
    );
    final id = idOf(listener);

    final reply = await _sendOnPostMessage(
      id,
      pigeon.WebMessageListenerMessage(data: 'from page', type: 0),
      'https://example.com',
      true,
    );
    await _sendOnPostMessage(
      id,
      pigeon.WebMessageListenerMessage(
        arrayBuffer: Uint8List.fromList([9, 8]),
        type: 1,
      ),
      null,
      false,
    );
    await _sendOnPostMessage(id, null, null, false);

    // A successful void reply carries no value and no error.
    expect(reply, isEmpty);
    expect(received, hasLength(3));
    expect(received[0].$1!.data, 'from page');
    expect(received[0].$1!.type, WebMessageType.STRING);
    expect(received[0].$2.toString(), 'https://example.com');
    expect(received[0].$3, isTrue);
    expect(received[1].$1!.data, Uint8List.fromList([9, 8]));
    expect(received[1].$1!.type, WebMessageType.ARRAY_BUFFER);
    expect(received[1].$2, isNull);
    expect(received[1].$3, isFalse);
    expect(received[2].$1, isNull);
    expect(identical(received[0].$4, received[1].$4), isTrue);
    expect(identical(received[1].$4, received[2].$4), isTrue);
  });

  test('the reply proxy posts the typed message to the listener', () async {
    final calls = <List<Object?>>[];
    PlatformJavaScriptReplyProxy? proxy;
    final listener = newListener(
      onPostMessage: (message, sourceOrigin, isMainFrame, replyProxy) =>
          proxy = replyProxy,
    );
    final id = idOf(listener);
    _mockPostMessage(id, calls);
    await _sendOnPostMessage(
      id,
      pigeon.WebMessageListenerMessage(data: 'hi', type: 0),
      null,
      true,
    );

    await proxy!.postMessage(WebMessage(data: 'hello'));
    await proxy!.postMessage(
      WebMessage(
        data: Uint8List.fromList([1, 2, 3]),
        type: WebMessageType.ARRAY_BUFFER,
      ),
    );

    expect(calls, hasLength(2));
    final text = calls[0].single! as pigeon.WebMessageListenerMessage;
    expect(text.data, 'hello');
    expect(text.arrayBuffer, isNull);
    expect(text.type, 0);
    final bytes = calls[1].single! as pigeon.WebMessageListenerMessage;
    expect(bytes.data, isNull);
    expect(bytes.arrayBuffer, Uint8List.fromList([1, 2, 3]));
    expect(bytes.type, 1);
  });

  test('a native error becomes a PlatformException', () async {
    PlatformJavaScriptReplyProxy? proxy;
    final listener = newListener(
      onPostMessage: (message, sourceOrigin, isMainFrame, replyProxy) =>
          proxy = replyProxy,
    );
    final id = idOf(listener);
    _mockPostMessage(
      id,
      [],
      reply: () =>
          throw PlatformException(code: 'error', message: 'postMessage failed'),
    );
    await _sendOnPostMessage(
      id,
      pigeon.WebMessageListenerMessage(data: 'hi', type: 0),
      null,
      true,
    );

    await expectLater(
      proxy!.postMessage(WebMessage(data: 'x')),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'postMessage failed'),
      ),
    );
  });

  test('the listener is identified by its id in toMap', () {
    final listener = newListener();

    expect(listener.toMap(), {
      'id': idOf(listener),
      'jsObjectName': 'bridge',
      'allowedOriginRules': ['*'],
    });
  });

  test('after dispose commands are no-ops and events are ignored', () async {
    final calls = <List<Object?>>[];
    PlatformJavaScriptReplyProxy? proxy;
    var received = 0;
    final listener = AndroidWebMessageListener(
      PlatformWebMessageListenerCreationParams(
        jsObjectName: 'bridge',
        allowedOriginRules: {'*'},
        onPostMessage: (message, sourceOrigin, isMainFrame, replyProxy) {
          received++;
          proxy = replyProxy;
        },
      ),
    );
    final id = idOf(listener);
    _mockPostMessage(id, calls);
    await _sendOnPostMessage(
      id,
      pigeon.WebMessageListenerMessage(data: 'hi', type: 0),
      null,
      true,
    );
    expect(received, 1);

    listener.dispose();
    await proxy!.postMessage(WebMessage(data: 'late'));
    await _sendOnPostMessage(
      id,
      pigeon.WebMessageListenerMessage(data: 'late', type: 0),
      null,
      true,
    );

    expect(calls, isEmpty);
    expect(received, 1);
  });
}
