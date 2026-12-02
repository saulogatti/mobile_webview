import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/headless_in_app_webview_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/HeadlessInAppWebViewApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// Size of the headless WebView in logical pixels (`-1` means fullscreen).
class AndroidHeadlessSize {
  AndroidHeadlessSize({required this.width, required this.height});

  double width;
  double height;
}

/// Singleton API: creates headless WebViews. No `messageChannelSuffix`.
@HostApi()
abstract class HeadlessInAppWebViewManagerHostApi {
  /// [params] is the creation map (initial request, settings, context menu,
  /// window id, user scripts, pull-to-refresh settings, initial size). It stays
  /// a map until settings and user scripts are typed.
  void run(String id, Map<String?, Object?> params);
}

/// Per-instance API (`messageChannelSuffix` = headless WebView id).
@HostApi()
abstract class HeadlessInAppWebViewHostApi {
  void dispose();

  void setSize(AndroidHeadlessSize size);

  AndroidHeadlessSize? getSize();
}

/// Java to Dart events (`messageChannelSuffix` = headless WebView id).
@FlutterApi()
abstract class HeadlessInAppWebViewFlutterApi {
  void onWebViewCreated();
}
