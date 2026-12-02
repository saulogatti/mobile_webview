import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/platform_util_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/PlatformUtilApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// Singleton manager. Android has no native `getWebCookieExpirationDate`
/// (it was never implemented), so it is not part of this contract.
@HostApi()
abstract class PlatformUtilHostApi {
  /// The Android SDK level as a string.
  String getSystemVersion();

  /// [date] is milliseconds since epoch. A null [locale] means `en_US` and a
  /// null [timezone] means `UTC`.
  String formatDate(int date, String format, String? locale, String? timezone);
}
