import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/android_pigeon_mock.dart';

const _target = 'com.pichillilorenzo/flutter_inappwebview_cookiemanager';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final url = WebUri('https://cookie-fixture.invalid/path');
  late AndroidCookieManager cookies;

  setUp(() => cookies = AndroidCookieManager.instance());

  test('setCookie sends every field to the cookie manager target', () async {
    final mock = AndroidPigeonMock()..onCommand('setCookie', (_, _) => true);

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
    final call = mock.single('setCookie');
    expect(call.target, _target);
    expect(call.arguments, {
      'url': url.toString(),
      'name': 'session',
      'value': 'abc',
      'domain': 'cookie-fixture.invalid',
      'path': '/',
      'expiresDate': '1700000000000',
      'maxAge': 60,
      'isSecure': true,
      'isHttpOnly': true,
      'sameSite': 'Lax',
    });
  });

  test('setCookie is false when Android answers null', () async {
    AndroidPigeonMock().onCommand('setCookie');

    expect(await cookies.setCookie(url: url, name: 'a', value: 'b'), isFalse);
  });

  test('getCookies maps every returned cookie', () async {
    AndroidPigeonMock().onCommand(
      'getCookies',
      (_, _) => [
        {
          'name': 'session',
          'value': 'abc',
          'expiresDate': null,
          'isSessionOnly': true,
          'domain': null,
          'sameSite': null,
          'isSecure': null,
          'isHttpOnly': null,
          'path': null,
        },
        {'name': 'theme', 'value': 'dark'},
      ],
    );

    final result = await cookies.getCookies(url: url);

    expect(result.map((c) => '${c.name}=${c.value}'), [
      'session=abc',
      'theme=dark',
    ]);
    expect(result.first.isSessionOnly, isTrue);
  });

  test('getCookie picks the cookie by name from getCookies', () async {
    final mock = AndroidPigeonMock()
      ..onCommand(
        'getCookies',
        (_, _) => [
          {'name': 'a', 'value': '1'},
          {'name': 'b', 'value': '2'},
        ],
      );

    final cookie = await cookies.getCookie(url: url, name: 'b');

    expect(cookie?.value, '2');
    expect(mock.single('getCookies').arguments, {'url': url.toString()});
  });

  test('delete commands send url, name, domain and path', () async {
    final mock = AndroidPigeonMock()
      ..onCommand('deleteCookie', (_, _) => true)
      ..onCommand('deleteCookies', (_, _) => true);

    await cookies.deleteCookie(url: url, name: 'a', domain: 'd.invalid');
    await cookies.deleteCookies(url: url, path: '/p');

    expect(mock.single('deleteCookie').arguments, {
      'url': url.toString(),
      'name': 'a',
      'domain': 'd.invalid',
      'path': '/',
    });
    expect(mock.single('deleteCookies').arguments, {
      'url': url.toString(),
      'domain': null,
      'path': '/p',
    });
  });

  test('deleteAllCookies, removeSessionCookies and flush', () async {
    final mock = AndroidPigeonMock()
      ..onCommand('deleteAllCookies', (_, _) => true)
      ..onCommand('removeSessionCookies', (_, _) => true)
      ..onCommand('flush');

    expect(await cookies.deleteAllCookies(), isTrue);
    expect(await cookies.removeSessionCookies(), isTrue);
    await cookies.flush();

    expect(mock.calls.map((c) => c.method), [
      'deleteAllCookies',
      'removeSessionCookies',
      'flush',
    ]);
    expect(mock.calls.every((c) => c.target == _target), isTrue);
  });
}
