// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import 'pigeon/cookie_manager_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidCookieManager].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformCookieManagerCreationParams] for
/// more information.
@immutable
class AndroidCookieManagerCreationParams
    extends PlatformCookieManagerCreationParams {
  /// Creates a new [AndroidCookieManagerCreationParams] instance.
  const AndroidCookieManagerCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformCookieManagerCreationParams params,
  ) : super();

  /// Creates a [AndroidCookieManagerCreationParams] instance based on [PlatformCookieManagerCreationParams].
  factory AndroidCookieManagerCreationParams.fromPlatformCookieManagerCreationParams(
    PlatformCookieManagerCreationParams params,
  ) {
    return AndroidCookieManagerCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformCookieManager}
class AndroidCookieManager extends PlatformCookieManager implements Disposable {
  /// Creates a new [AndroidCookieManager].
  AndroidCookieManager(PlatformCookieManagerCreationParams params)
    : super.implementation(
        params is AndroidCookieManagerCreationParams
            ? params
            : AndroidCookieManagerCreationParams.fromPlatformCookieManagerCreationParams(
                params,
              ),
      );

  static final pigeon.CookieManagerHostApi _hostApi =
      pigeon.CookieManagerHostApi();

  static final AndroidCookieManager _staticValue = AndroidCookieManager(
    AndroidCookieManagerCreationParams(PlatformCookieManagerCreationParams()),
  );

  factory AndroidCookieManager.static() {
    return _staticValue;
  }

  static AndroidCookieManager? _instance;

  ///Gets the [AndroidCookieManager] shared instance.
  static AndroidCookieManager instance() {
    return (_instance != null) ? _instance! : _init();
  }

  static AndroidCookieManager _init() {
    _instance = AndroidCookieManager(
      AndroidCookieManagerCreationParams(
        const PlatformCookieManagerCreationParams(),
      ),
    );
    return _instance!;
  }

  Cookie _toCookie(pigeon.AndroidCookie cookie) {
    return Cookie(
      name: cookie.name,
      value: cookie.value,
      expiresDate: cookie.expiresDate,
      isSessionOnly: cookie.isSessionOnly,
      domain: cookie.domain,
      sameSite: HTTPCookieSameSitePolicy.fromNativeValue(cookie.sameSite),
      isSecure: cookie.isSecure,
      isHttpOnly: cookie.isHttpOnly,
      path: cookie.path,
    );
  }

  @override
  Future<bool> setCookie({
    required WebUri url,
    required String name,
    required String value,
    String path = "/",
    String? domain,
    int? expiresDate,
    int? maxAge,
    bool? isSecure,
    bool? isHttpOnly,
    HTTPCookieSameSitePolicy? sameSite,
    PlatformInAppWebViewController? webViewController,
  }) async {
    assert(url.toString().isNotEmpty);
    assert(name.isNotEmpty);
    assert(path.isNotEmpty);

    return await _hostApi.setCookie(
      pigeon.AndroidCookieWriteRequest(
        url: url.toString(),
        name: name,
        value: value,
        path: path,
        domain: domain,
        expiresDate: expiresDate,
        maxAge: maxAge,
        isSecure: isSecure,
        isHttpOnly: isHttpOnly,
        sameSite: sameSite?.toNativeValue(),
      ),
    );
  }

  @override
  Future<List<Cookie>> getCookies({
    required WebUri url,
    PlatformInAppWebViewController? webViewController,
  }) async {
    assert(url.toString().isNotEmpty);

    final cookies = await _hostApi.getCookies(url.toString());
    return cookies.map(_toCookie).toList();
  }

  @override
  Future<Cookie?> getCookie({
    required WebUri url,
    required String name,
    PlatformInAppWebViewController? webViewController,
  }) async {
    assert(url.toString().isNotEmpty);
    assert(name.isNotEmpty);

    final cookies = await _hostApi.getCookies(url.toString());
    for (final cookie in cookies) {
      if (cookie.name == name) {
        return _toCookie(cookie);
      }
    }
    return null;
  }

  @override
  Future<bool> deleteCookie({
    required WebUri url,
    required String name,
    String path = "/",
    String? domain,
    PlatformInAppWebViewController? webViewController,
  }) async {
    assert(url.toString().isNotEmpty);
    assert(name.isNotEmpty);

    return await _hostApi.deleteCookie(url.toString(), name, path, domain);
  }

  @override
  Future<bool> deleteCookies({
    required WebUri url,
    String path = "/",
    String? domain,
    PlatformInAppWebViewController? webViewController,
  }) async {
    assert(url.toString().isNotEmpty);

    return await _hostApi.deleteCookies(url.toString(), path, domain);
  }

  @override
  Future<bool> deleteAllCookies() async {
    return await _hostApi.deleteAllCookies();
  }

  @override
  Future<bool> removeSessionCookies() async {
    return await _hostApi.removeSessionCookies();
  }

  @override
  Future<void> flush() async {
    await _hostApi.flush();
  }

  @override
  void dispose() {
    // empty
  }
}
