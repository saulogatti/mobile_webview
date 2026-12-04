import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/proxy_controller_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/ProxyControllerApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// One proxy rule (`ProxyConfig.addProxyRule`). [schemeFilter] is the native
/// value of `ProxySchemeFilter` (`*`, `http` or `https`).
class ProxyOverrideRule {
  ProxyOverrideRule({required this.url, this.schemeFilter});

  String url;
  String? schemeFilter;
}

/// The Android `ProxySettings` sent to `ProxyController.setProxyOverride`.
class ProxyOverrideSettings {
  ProxyOverrideSettings({
    required this.bypassRules,
    required this.directs,
    required this.proxyRules,
    required this.reverseBypassEnabled,
    this.bypassSimpleHostnames,
    this.removeImplicitRules,
  });

  List<String> bypassRules;
  List<String> directs;
  List<ProxyOverrideRule> proxyRules;
  bool reverseBypassEnabled;
  bool? bypassSimpleHostnames;
  bool? removeImplicitRules;
}

/// Singleton manager. Both calls complete once the WebView applied the change;
/// when `ProxyController` is unsupported they complete without doing anything.
@HostApi()
abstract class ProxyControllerHostApi {
  @async
  void setProxyOverride(ProxyOverrideSettings settings);

  @async
  void clearProxyOverride();
}
