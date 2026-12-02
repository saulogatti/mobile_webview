import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/in_app_webview_manager_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/InAppWebViewManagerApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// The package of the WebView implementation in use
/// (`WebViewCompat.getCurrentWebViewPackage`).
class AndroidWebViewPackageInfo {
  AndroidWebViewPackageInfo({this.packageName, this.versionName});

  String? packageName;
  String? versionName;
}

/// Singleton manager with the static WebView commands (no
/// `messageChannelSuffix`). Calls that need a WebView feature the device does
/// not have complete with the same defaults as before (`null` or `false`).
@HostApi()
abstract class InAppWebViewManagerHostApi {
  @async
  String? getDefaultUserAgent();

  @async
  bool clearClientCertPreferences();

  @async
  String? getSafeBrowsingPrivacyPolicyUrl();

  @async
  bool setSafeBrowsingAllowlist(List<String> hosts);

  @async
  AndroidWebViewPackageInfo? getCurrentWebViewPackage();

  @async
  void setWebContentsDebuggingEnabled(bool debuggingEnabled);

  @async
  String? getVariationsHeader();

  @async
  bool isMultiProcessEnabled();

  @async
  void disableWebView();

  @async
  void disposeKeepAlive(String keepAliveId);

  @async
  void clearAllCache(bool includeDiskFiles);

  @async
  void enableSlowWholeDocumentDraw();

  @async
  void setJavaScriptBridgeName(String bridgeName);

  @async
  String? getJavaScriptBridgeName();
}
