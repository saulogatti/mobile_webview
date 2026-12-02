import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/web_message_channel_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_android/src/web_message/web_message_port.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _id = 'channel-fixture';
const _hostPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.WebMessageChannelHostApi';
const _eventPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.WebMessageChannelFlutterApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Fakes `WebMessageChannelHostApi.<method>.<id>` and records its arguments.
/// Throwing a [PlatformException] from [reply] sends a Pigeon error back.
void _mock(
  String method,
  List<(String, List<Object?>)> calls, {
  Object? Function()? reply,
}) {
  final channel = BasicMessageChannel<Object?>(
    '$_hostPrefix.$method.$_id',
    pigeon.WebMessageChannelHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    calls.add((method, (message as List<Object?>?) ?? <Object?>[]));
    try {
      return <Object?>[reply?.call()];
    } on PlatformException catch (error) {
      return <Object?>[error.code, error.message, error.details];
    }
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
}

/// Sends `WebMessageChannelFlutterApi.onMessage` as Java would.
Future<Object?> _sendOnMessage(
  int index,
  pigeon.WebMessageChannelMessage? message,
) async {
  const codec = pigeon.WebMessageChannelFlutterApi.pigeonChannelCodec;
  final reply = await _messenger.handlePlatformMessage(
    '$_eventPrefix.onMessage.$_id',
    codec.encodeMessage(<Object?>[index, message]),
    (_) {},
  );
  return reply == null ? null : codec.decodeMessage(reply);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  AndroidWebMessageChannel newChannel() {
    final channel = AndroidWebMessageChannel.static().fromMap({'id': _id})!;
    addTearDown(channel.dispose);
    return channel;
  }

  test('port commands carry the index and the typed message', () async {
    final calls = <(String, List<Object?>)>[];
    for (final method in ['setWebMessageCallback', 'postMessage', 'close']) {
      _mock(method, calls);
    }
    final channel = newChannel();

    await channel.port1.setWebMessageCallback((message) {});
    await channel.port2.postMessage(WebMessage(data: 'hello'));
    await channel.port1.postMessage(
      WebMessage(
        data: Uint8List.fromList([1, 2, 3]),
        type: WebMessageType.ARRAY_BUFFER,
        ports: [channel.port2],
      ),
    );
    await channel.port2.close();

    expect(calls.map((call) => call.$1), [
      'setWebMessageCallback',
      'postMessage',
      'postMessage',
      'close',
    ]);
    expect(calls[0].$2, [0]);
    expect(calls[1].$2[0], 1);
    final text = calls[1].$2[1]! as pigeon.WebMessageChannelMessage;
    expect(text.data, 'hello');
    expect(text.arrayBuffer, isNull);
    expect(text.type, 0);
    expect(text.ports, isEmpty);
    expect(calls[2].$2[0], 0);
    final bytes = calls[2].$2[1]! as pigeon.WebMessageChannelMessage;
    expect(bytes.data, isNull);
    expect(bytes.arrayBuffer, Uint8List.fromList([1, 2, 3]));
    expect(bytes.type, 1);
    expect(bytes.ports.single.index, 1);
    expect(bytes.ports.single.webMessageChannelId, _id);
    expect(calls[3].$2, [1]);
  });

  test('a native error becomes a PlatformException', () async {
    final calls = <(String, List<Object?>)>[];
    _mock(
      'close',
      calls,
      reply: () => throw PlatformException(
        code: 'WebMessageChannel',
        message: 'port already closed',
      ),
    );
    final channel = newChannel();

    await expectLater(
      channel.port1.close(),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'WebMessageChannel')
            .having((e) => e.message, 'message', 'port already closed'),
      ),
    );
  });

  test(
    'onMessage reaches the callback of the port with the same index',
    () async {
      _mock('setWebMessageCallback', []);
      final channel = newChannel();
      final first = <WebMessage?>[];
      final second = <WebMessage?>[];
      await channel.port1.setWebMessageCallback(first.add);
      await channel.port2.setWebMessageCallback(second.add);

      final reply = await _sendOnMessage(
        0,
        pigeon.WebMessageChannelMessage(data: 'from page', type: 0, ports: []),
      );
      await _sendOnMessage(
        1,
        pigeon.WebMessageChannelMessage(
          arrayBuffer: Uint8List.fromList([9, 8]),
          type: 1,
          ports: [],
        ),
      );
      await _sendOnMessage(1, null);

      // A successful void reply carries no value and no error.
    expect(reply, isEmpty);
      expect(first.single!.data, 'from page');
      expect(first.single!.type, WebMessageType.STRING);
      expect(second, hasLength(2));
      expect(second.first!.data, Uint8List.fromList([9, 8]));
      expect(second.first!.type, WebMessageType.ARRAY_BUFFER);
      expect(second.last, isNull);
    },
  );

  test('after dispose commands are no-ops and events are ignored', () async {
    final calls = <(String, List<Object?>)>[];
    _mock('close', calls);
    final channel = AndroidWebMessageChannel.static().fromMap({'id': _id})!;
    final received = <WebMessage?>[];
    (channel.port1 as AndroidWebMessagePort).onMessage = received.add;

    channel.dispose();
    await channel.port1.close();
    await _sendOnMessage(
      0,
      pigeon.WebMessageChannelMessage(data: 'late', type: 0, ports: []),
    );

    expect(calls, isEmpty);
    expect(received, isEmpty);
  });
}
