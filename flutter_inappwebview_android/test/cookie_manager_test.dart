import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/cookie_manager_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

const _prefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.CookieManagerHostApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Fakes `CookieManagerHostApi.<method>` and returns the received messages.
List<Object?> _mock(
  String method, {
  List<Object?> reply = const <Object?>[null],
}) {
  final received = <Object?>[];
  final channel = BasicMessageChannel<Object?>(
    '$_prefix.$method',
    pigeon.CookieManagerHostApi.pigeonChannelCodec,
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

  final url = WebUri('https://cookie-fixture.invalid/path');
  late AndroidCookieManager cookies;

  setUp(() => cookies = AndroidCookieManager.instance());

  test('setCookie sends every field to the cookie manager', () async {
    final received = _mock('setCookie', reply: [true]);

    final ok = await cookies.setCookie(
      url: url,
      name: 'session',
      value: 'abc',
      domain: 'cookie-fixture.invalid',
      expiresDate: 1700000000000,
      maxAge: 60,
      isSecure: true,
      isHttpOnly: true,
      sameSite: HTTPCookieSameSitePolicy.LAX,
    );

    expect(ok, isTrue);
    expect(received, hasLength(1));
    final request =
        (received.single! as List<Object?>).single!
            as pigeon.AndroidCookieWriteRequest;
    expect(request.url, url.toString());
    expect(request.name, 'session');
    expect(request.value, 'abc');
    expect(request.domain, 'cookie-fixture.invalid');
    expect(request.path, '/');
    expect(request.expiresDate, 1700000000000);
    expect(request.maxAge, 60);
    expect(request.isSecure, isTrue);
    expect(request.isHttpOnly, isTrue);
    expect(request.sameSite, 'Lax');
  });

  test('setCookie keeps optional fields null', () async {
    final received = _mock('setCookie', reply: [false]);

    final ok = await cookies.setCookie(url: url, name: 'a', value: 'b');

    expect(ok, isFalse);
    final request =
        (received.single! as List<Object?>).single!
            as pigeon.AndroidCookieWriteRequest;
    expect(request.domain, isNull);
    expect(request.expiresDate, isNull);
    expect(request.maxAge, isNull);
    expect(request.isSecure, isNull);
    expect(request.isHttpOnly, isNull);
    expect(request.sameSite, isNull);
  });

  test('getCookies maps every returned cookie', () async {
    final received = _mock(
      'getCookies',
      reply: [
        [
          pigeon.AndroidCookie(
            name: 'session',
            value: 'abc',
            isSessionOnly: true,
          ),
          pigeon.AndroidCookie(name: 'theme', value: 'dark'),
        ],
      ],
    );

    final result = await cookies.getCookies(url: url);

    expect(received.single, [url.toString()]);
    expect(result.map((c) => '${c.name}=${c.value}'), [
      'session=abc',
      'theme=dark',
    ]);
    expect(result.first.isSessionOnly, isTrue);
    expect(result.first.domain, isNull);
    expect(result.first.sameSite, isNull);
  });

  test('getCookies maps full cookie info', () async {
    _mock(
      'getCookies',
      reply: [
        [
          pigeon.AndroidCookie(
            name: 'a',
            value: '1',
            expiresDate: 1700000000000,
            domain: 'cookie-fixture.invalid',
            sameSite: 'Lax',
            isSecure: true,
            isHttpOnly: false,
            path: '/p',
          ),
        ],
      ],
    );

    final cookie = (await cookies.getCookies(url: url)).single;

    expect(cookie.expiresDate, 1700000000000);
    expect(cookie.domain, 'cookie-fixture.invalid');
    expect(cookie.sameSite, HTTPCookieSameSitePolicy.LAX);
    expect(cookie.isSecure, isTrue);
    expect(cookie.isHttpOnly, isFalse);
    expect(cookie.path, '/p');
  });

  test('getCookie picks the cookie by name from getCookies', () async {
    final received = _mock(
      'getCookies',
      reply: [
        [
          pigeon.AndroidCookie(name: 'a', value: '1'),
          pigeon.AndroidCookie(name: 'b', value: '2'),
        ],
      ],
    );

    final cookie = await cookies.getCookie(url: url, name: 'b');

    expect(cookie?.value, '2');
    expect(received.single, [url.toString()]);
    expect(await cookies.getCookie(url: url, name: 'missing'), isNull);
  });

  test('delete commands send url, name, path and domain', () async {
    final deleteOne = _mock('deleteCookie', reply: [true]);
    final deleteMany = _mock('deleteCookies', reply: [true]);

    expect(
      await cookies.deleteCookie(url: url, name: 'a', domain: 'd.invalid'),
      isTrue,
    );
    expect(await cookies.deleteCookies(url: url, path: '/p'), isTrue);

    expect(deleteOne.single, [url.toString(), 'a', '/', 'd.invalid']);
    expect(deleteMany.single, [url.toString(), '/p', null]);
  });

  test('deleteAllCookies, removeSessionCookies and flush', () async {
    final deleteAll = _mock('deleteAllCookies', reply: [true]);
    final removeSession = _mock('removeSessionCookies', reply: [false]);
    final flush = _mock('flush');

    expect(await cookies.deleteAllCookies(), isTrue);
    expect(await cookies.removeSessionCookies(), isFalse);
    await cookies.flush();

    expect(deleteAll.single, isNull);
    expect(removeSession.single, isNull);
    expect(flush.single, isNull);
  });

  test('native errors surface as PlatformException', () async {
    _mock('deleteAllCookies', reply: ['error', 'boom', null]);

    await expectLater(
      cookies.deleteAllCookies(),
      throwsA(
        isA<PlatformException>()
            .having((e) => e.code, 'code', 'error')
            .having((e) => e.message, 'message', 'boom'),
      ),
    );
  });
}
