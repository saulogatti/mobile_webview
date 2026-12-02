import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

///{@macro flutter_inappwebview_platform_interface.PlatformCookieManager}
class IOSCookieManager extends PlatformCookieManager implements Disposable {
  static final IOSCookieManager _staticValue = IOSCookieManager(
    const IOSCookieManagerCreationParams(PlatformCookieManagerCreationParams()),
  );

  static IOSCookieManager? _instance;

  /// Creates a new [IOSCookieManager].
  IOSCookieManager(PlatformCookieManagerCreationParams params)
    : super.implementation(
        params is IOSCookieManagerCreationParams
            ? params
            : IOSCookieManagerCreationParams.fromPlatformCookieManagerCreationParams(params),
      );

  static final _hostApi = pigeon.CookieManagerHostApi();

  factory IOSCookieManager.static() {
    return _staticValue;
  }

  @override
  Future<bool> deleteAllCookies() => _hostApi.deleteAllCookies();

  @override
  Future<bool> deleteCookie({
    required WebUri url,
    required String name,
    String path = "/",
    String? domain,
    PlatformInAppWebViewController? webViewController,
  }) async {
    assert(url.toString().isNotEmpty, 'URL must not be empty');
    assert(name.isNotEmpty, 'Cookie name must not be empty');
    return _hostApi.deleteCookie(url.toString(), name, path, domain);
  }

  @override
  Future<bool> deleteCookies({
    required WebUri url,
    String path = "/",
    String? domain,
    PlatformInAppWebViewController? webViewController,
  }) async {
    assert(url.toString().isNotEmpty, 'URL must not be empty');
    return _hostApi.deleteCookies(url.toString(), path, domain);
  }

  @override
  void dispose() {
    // The host API is shared by the plugin.
  }

  @override
  Future<List<Cookie>> getAllCookies() async => (await _hostApi.getAllCookies()).map(_decodeCookie).toList();

  @override
  Future<Cookie?> getCookie({
    required WebUri url,
    required String name,
    PlatformInAppWebViewController? webViewController,
  }) async {
    assert(name.isNotEmpty, 'Cookie name must not be empty');
    final cookies = await getCookies(url: url, webViewController: webViewController);
    return cookies.where((cookie) => cookie.name == name).firstOrNull;
  }

  @override
  Future<List<Cookie>> getCookies({
    required WebUri url,
    PlatformInAppWebViewController? webViewController,
  }) async {
    assert(url.toString().isNotEmpty, 'URL must not be empty');
    return (await _hostApi.getCookies(url.toString())).map(_decodeCookie).toList();
  }

  static Cookie _decodeCookie(pigeon.WebViewCookie cookie) => Cookie(
    name: cookie.name,
    value: cookie.value,
    expiresDate: cookie.expiresDateMilliseconds,
    isSessionOnly: cookie.isSessionOnly,
    domain: cookie.domain,
    sameSite: HTTPCookieSameSitePolicy.fromNativeValue(cookie.sameSite),
    isSecure: cookie.isSecure,
    isHttpOnly: cookie.isHttpOnly,
    path: cookie.path,
  );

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
    assert(url.toString().isNotEmpty, 'URL must not be empty');
    assert(name.isNotEmpty, 'Cookie name must not be empty');
    assert(path.isNotEmpty, 'Cookie path must not be empty');

    return _hostApi.setCookie(
      pigeon.CookieWriteRequest(
        url: url.toString(),
        name: name,
        value: value,
        path: path,
        domain: domain,
        expiresDateMilliseconds: expiresDate,
        maxAge: maxAge,
        isSecure: isSecure,
        isHttpOnly: isHttpOnly,
        sameSite: sameSite?.toNativeValue(),
      ),
    );
  }

  ///Gets the [IOSCookieManager] shared instance.
  static IOSCookieManager instance() {
    return (_instance != null) ? _instance! : _init();
  }

  static IOSCookieManager _init() {
    _instance = IOSCookieManager(const IOSCookieManagerCreationParams(PlatformCookieManagerCreationParams()));
    return _instance!;
  }
}

/// Object specifying creation parameters for creating a [IOSCookieManager].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformCookieManagerCreationParams] for
/// more information.
@immutable
class IOSCookieManagerCreationParams extends PlatformCookieManagerCreationParams {
  /// Creates a new [IOSCookieManagerCreationParams] instance.
  const IOSCookieManagerCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformCookieManagerCreationParams params,
  ) : super();

  /// Creates a [IOSCookieManagerCreationParams] instance based on [PlatformCookieManagerCreationParams].
  factory IOSCookieManagerCreationParams.fromPlatformCookieManagerCreationParams(
    PlatformCookieManagerCreationParams params,
  ) {
    return IOSCookieManagerCreationParams(params);
  }
}
