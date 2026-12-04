import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/in_app_browser_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/InAppBrowserApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// Singleton manager that opens `InAppBrowser` activities (no suffix).
///
/// [params] keeps the old argument map (`urlRequest`, `assetFilePath`, `data`,
/// `mimeType`, `encoding`, `baseUrl`, `historyUrl`, `settings`, `contextMenu`,
/// `windowId`, `initialUserScripts`, `pullToRefreshSettings` and `menuItems`);
/// settings, user scripts and context menu become typed in later slices. The
/// browser [id] is the suffix of [InAppBrowserHostApi] and
/// [InAppBrowserFlutterApi], so Dart registers the FlutterApi before `open`.
@HostApi()
abstract class InAppBrowserManagerHostApi {
  void open(String id, Map<String?, Object?> params);

  void openWithSystemBrowser(String url);
}

/// Per-browser API (`messageChannelSuffix` = browser id). The embedded
/// WebView keeps talking on its own channel.
@HostApi()
abstract class InAppBrowserHostApi {
  void show();

  void hide();

  bool isHidden();

  void close();

  void setSettings(Map<String?, Object?> settings);

  Map<String?, Object?>? getSettings();
}

/// Java to Dart events (`messageChannelSuffix` = browser id).
@FlutterApi()
abstract class InAppBrowserFlutterApi {
  void onBrowserCreated();

  void onExit();

  void onMenuItemClicked(int id);
}
