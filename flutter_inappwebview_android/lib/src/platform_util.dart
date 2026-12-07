// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'package:flutter/services.dart';

import 'pigeon/platform_util_api.g.dart' as pigeon;

///Platform native utilities
class PlatformUtil {
  static PlatformUtil? _instance;
  static final pigeon.PlatformUtilHostApi _hostApi =
      pigeon.PlatformUtilHostApi();

  PlatformUtil._();

  ///Get [PlatformUtil] instance.
  static PlatformUtil instance() {
    return (_instance != null) ? _instance! : _init();
  }

  static PlatformUtil _init() {
    _instance = PlatformUtil._();
    return _instance!;
  }

  String? _cachedSystemVersion;

  ///Get current platform system version.
  Future<String> getSystemVersion() async {
    if (_cachedSystemVersion != null) {
      return _cachedSystemVersion!;
    }
    _cachedSystemVersion = await _hostApi.getSystemVersion();
    return _cachedSystemVersion!;
  }

  ///Format date.
  Future<String> formatDate({
    required DateTime date,
    required String format,
    String locale = "en_US",
    String timezone = "UTC",
  }) async {
    return await _hostApi.formatDate(
      date.millisecondsSinceEpoch,
      format,
      locale,
      timezone,
    );
  }

  ///Get cookie expiration date used by Web platform.
  ///
  ///Not implemented on Android: it always throws [MissingPluginException],
  ///like before.
  Future<String> getWebCookieExpirationDate({required DateTime date}) async {
    throw MissingPluginException(
      'No implementation found for method getWebCookieExpirationDate on channel '
      'com.pichillilorenzo/flutter_inappwebview_platformutil',
    );
  }
}
