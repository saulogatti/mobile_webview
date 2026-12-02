import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/cookie_manager_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/CookieManagerApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// A cookie to write with `CookieManager.setCookie`. [expiresDate] is a Unix
/// timestamp in milliseconds, [maxAge] is in seconds and [sameSite] is the
/// native value of `HTTPCookieSameSitePolicy` (`Lax`, `Strict` or `None`).
class AndroidCookieWriteRequest {
  AndroidCookieWriteRequest({
    required this.url,
    required this.name,
    required this.value,
    required this.path,
    this.domain,
    this.expiresDate,
    this.maxAge,
    this.isSecure,
    this.isHttpOnly,
    this.sameSite,
  });

  String url;
  String name;
  String value;
  String path;
  String? domain;
  int? expiresDate;
  int? maxAge;
  bool? isSecure;
  bool? isHttpOnly;
  String? sameSite;
}

/// A cookie read from `CookieManager`. Only [name] and [value] are always
/// known; the other fields depend on `WebViewFeature.GET_COOKIE_INFO`.
class AndroidCookie {
  AndroidCookie({
    required this.name,
    required this.value,
    this.expiresDate,
    this.isSessionOnly,
    this.domain,
    this.sameSite,
    this.isSecure,
    this.isHttpOnly,
    this.path,
  });

  String name;
  String value;
  int? expiresDate;
  bool? isSessionOnly;
  String? domain;
  String? sameSite;
  bool? isSecure;
  bool? isHttpOnly;
  String? path;
}

/// Singleton manager (no `messageChannelSuffix`).
@HostApi()
abstract class CookieManagerHostApi {
  @async
  bool setCookie(AndroidCookieWriteRequest request);

  List<AndroidCookie> getCookies(String url);

  @async
  bool deleteCookie(String url, String name, String path, String? domain);

  bool deleteCookies(String url, String path, String? domain);

  @async
  bool deleteAllCookies();

  @async
  bool removeSessionCookies();

  void flush();
}
