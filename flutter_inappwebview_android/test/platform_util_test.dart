import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/src/pigeon/platform_util_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_android/src/platform_util.dart';
import 'package:flutter_test/flutter_test.dart';

const _prefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.PlatformUtilHostApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Fakes `PlatformUtilHostApi.<method>` and returns the received messages.
List<Object?> _mock(
  String method, {
  List<Object?> reply = const <Object?>[null],
}) {
  final received = <Object?>[];
  final channel = BasicMessageChannel<Object?>(
    '$_prefix.$method',
    pigeon.PlatformUtilHostApi.pigeonChannelCodec,
  );
  _messenger.setMockDecodedMessageHandler<Object?>(channel, (message) async {
    received.add(message);
    return reply;
  });
  addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
  return received;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('getSystemVersion parses the reply and caches it', () async {
    final received = _mock('getSystemVersion', reply: <Object?>['34']);

    final util = PlatformUtil.instance();
    expect(await util.getSystemVersion(), '34');
    expect(await util.getSystemVersion(), '34');
    expect(received, hasLength(1));
  });

  test('formatDate sends date, format, locale and timezone', () async {
    final received = _mock('formatDate', reply: <Object?>['2024-01-02']);
    final date = DateTime.fromMillisecondsSinceEpoch(1704153600000);

    final formatted = await PlatformUtil.instance().formatDate(
      date: date,
      format: 'yyyy-MM-dd',
    );

    expect(formatted, '2024-01-02');
    expect(received.single, [1704153600000, 'yyyy-MM-dd', 'en_US', 'UTC']);
  });

  test('formatDate sends custom locale and timezone', () async {
    final received = _mock('formatDate', reply: <Object?>['x']);

    await PlatformUtil.instance().formatDate(
      date: DateTime.fromMillisecondsSinceEpoch(0),
      format: 'HH',
      locale: 'pt_BR',
      timezone: 'America/Sao_Paulo',
    );

    expect(received.single, [0, 'HH', 'pt_BR', 'America/Sao_Paulo']);
  });

  test('native errors reach the caller as PlatformException', () async {
    _mock('formatDate', reply: <Object?>['error', 'boom', null]);

    await expectLater(
      PlatformUtil.instance().formatDate(
        date: DateTime.fromMillisecondsSinceEpoch(0),
        format: 'bad',
      ),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'boom'),
      ),
    );
  });

  test('getWebCookieExpirationDate is still not implemented', () async {
    await expectLater(
      PlatformUtil.instance().getWebCookieExpirationDate(
        date: DateTime.fromMillisecondsSinceEpoch(0),
      ),
      throwsA(isA<MissingPluginException>()),
    );
  });
}
