import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/webview_asset_loader_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _eventPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.CustomPathHandlerFlutterApi.handle';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

class _Events extends PlatformPathHandlerEvents {
  _Events(this._onHandle);

  final Future<WebResourceResponse?> Function(String path) _onHandle;

  @override
  Future<WebResourceResponse?> handle(String path) => _onHandle(path);
}

AndroidCustomPathHandler _newHandler() => AndroidCustomPathHandler(
  AndroidCustomPathHandlerCreationParams(
    PlatformCustomPathHandlerCreationParams(
      PlatformPathHandlerCreationParams(path: '/custom/'),
    ),
  ),
);

/// Sends `handle` from the fake Android side on the channel of [id] and
/// returns the decoded Pigeon reply: `[value]` or `[code, message, details]`.
Future<List<Object?>?> _sendHandle(String id, String path) async {
  const codec = pigeon.CustomPathHandlerFlutterApi.pigeonChannelCodec;
  final completer = Completer<ByteData?>();
  _messenger.handlePlatformMessage(
    '$_eventPrefix.$id',
    codec.encodeMessage(<Object?>[path]),
    completer.complete,
  );
  final reply = await completer.future;
  return codec.decodeMessage(reply) as List<Object?>?;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('toMap keeps path, type and id', () {
    final handler = _newHandler();
    addTearDown(
      () => pigeon.CustomPathHandlerFlutterApi.setUp(
        null,
        messageChannelSuffix: handler.toMap()['id'] as String,
      ),
    );

    final map = handler.toMap();
    expect(map['path'], '/custom/');
    expect(map['type'], 'CustomPathHandler');
    expect(map['id'], isA<String>());
  });

  test('handle reaches the event handler and replies the response', () async {
    final handler = _newHandler();
    final id = handler.toMap()['id'] as String;
    addTearDown(
      () => pigeon.CustomPathHandlerFlutterApi.setUp(
        null,
        messageChannelSuffix: id,
      ),
    );
    String? seen;
    handler.eventHandler = _Events((path) async {
      seen = path;
      return WebResourceResponse(
        contentType: 'text/html',
        contentEncoding: 'utf-8',
        data: Uint8List.fromList(<int>[1, 2, 3]),
        headers: <String, String>{'x': 'y'},
        statusCode: 200,
        reasonPhrase: 'OK',
      );
    });

    final reply = await _sendHandle(id, 'index.html');

    expect(seen, 'index.html');
    final response = reply!.single! as pigeon.CustomPathHandlerResponse;
    expect(response.contentType, 'text/html');
    expect(response.contentEncoding, 'utf-8');
    expect(response.data, Uint8List.fromList(<int>[1, 2, 3]));
    expect(response.headers, <String?, String?>{'x': 'y'});
    expect(response.statusCode, 200);
    expect(response.reasonPhrase, 'OK');
  });

  test('handle replies null when the event handler does', () async {
    final handler = _newHandler();
    final id = handler.toMap()['id'] as String;
    addTearDown(
      () => pigeon.CustomPathHandlerFlutterApi.setUp(
        null,
        messageChannelSuffix: id,
      ),
    );
    handler.eventHandler = _Events((path) async => null);

    expect(await _sendHandle(id, 'missing.html'), <Object?>[null]);
  });

  test('handle stops answering after dispose', () async {
    final handler = _newHandler();
    final id = handler.toMap()['id'] as String;

    handler.dispose();

    // No handler is registered any more, so nothing answers on the channel.
    final completer = Completer<ByteData?>();
    const codec = pigeon.CustomPathHandlerFlutterApi.pigeonChannelCodec;
    _messenger.handlePlatformMessage(
      '$_eventPrefix.$id',
      codec.encodeMessage(<Object?>['index.html']),
      completer.complete,
    );
    // A registered handler always replies; an unregistered channel gives null.
    expect(await completer.future, isNull);
  });

  test('each handler listens on its own id', () async {
    final first = _newHandler();
    final second = _newHandler();
    final firstId = first.toMap()['id'] as String;
    final secondId = second.toMap()['id'] as String;
    addTearDown(() {
      pigeon.CustomPathHandlerFlutterApi.setUp(
        null,
        messageChannelSuffix: firstId,
      );
      pigeon.CustomPathHandlerFlutterApi.setUp(
        null,
        messageChannelSuffix: secondId,
      );
    });
    expect(firstId, isNot(secondId));
    first.eventHandler = _Events((path) async => null);
    second.eventHandler = _Events(
      (path) async => WebResourceResponse(contentType: 'text/plain'),
    );

    expect(await _sendHandle(firstId, 'a'), <Object?>[null]);
    final reply = await _sendHandle(secondId, 'a');
    expect(
      (reply!.single! as pigeon.CustomPathHandlerResponse).contentType,
      'text/plain',
    );
  });
}
