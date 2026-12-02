import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/in_app_webview_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/InAppWebViewApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// The fields of a `URLRequest` that Android reads. [method] `POST` sends
/// [body]; otherwise [headers] (when not null) are sent with a GET.
class AndroidURLRequest {
  AndroidURLRequest({this.url, this.method, this.body, this.headers});

  String? url;
  String? method;
  Uint8List? body;
  Map<String?, String?>? headers;
}

/// The result of `WebView.getHitTestResult`: the native `HitTestResult` type
/// and its extra string.
class AndroidHitTestResult {
  AndroidHitTestResult({this.type, this.extra});

  int? type;
  String? extra;
}

/// The `src`, `url` and `title` found by `WebView.requestFocusNodeHref`.
class AndroidRequestFocusNodeHrefResult {
  AndroidRequestFocusNodeHrefResult({this.url, this.title, this.src});

  String? url;
  String? title;
  String? src;
}

/// The image `url` found by `WebView.requestImageRef`.
class AndroidRequestImageRefResult {
  AndroidRequestImageRefResult({this.url});

  String? url;
}

/// Commands of one WebView (Dart to Java).
///
/// `messageChannelSuffix` is the old channel name without the
/// `com.pichillilorenzo/` prefix: `flutter_inappwebview_<id>` for an
/// `InAppWebView` or a headless WebView and `flutter_inappbrowser_<id>` for the
/// WebView of an `InAppBrowser`, so a browser and a WebView with the same id
/// never collide. WebView events still use the adapter until slice 4e2.
///
/// [getCopyBackForwardList] and [getCertificate] keep the old maps (`list`,
/// `currentIndex`; `issuedBy`, `issuedTo`, ...) that the platform interface
/// parses with `fromMap`.
///
/// Part B (scripts and messaging): the user script, content world, web message
/// and tag attribute maps stay untyped until slice 4f; Java restores their
/// ints with `PigeonValues` before the legacy parsers read them.
/// [evaluateJavascript] and [callAsyncJavaScript] return the raw string that
/// the WebView produced (a JSON text); Dart decodes it as it always did.
///
/// Part C (view, scroll, zoom, input, print, screenshot, settings): the
/// screenshot configuration, print settings, focus rect and WebView settings
/// maps stay untyped until slice 4f; Java restores their ints with
/// `PigeonValues`.
@HostApi()
abstract class InAppWebViewHostApi {
  void loadUrl(AndroidURLRequest urlRequest);

  void postUrl(String url, Uint8List postData);

  void loadData(
    String data,
    String mimeType,
    String encoding,
    String baseUrl,
    String historyUrl,
  );

  void loadFile(String assetFilePath);

  void reload();

  void goBack();

  void goForward();

  void goBackOrForward(int steps);

  bool canGoBack();

  bool canGoForward();

  bool canGoBackOrForward(int steps);

  void stopLoading();

  bool isLoading();

  String? getUrl();

  String? getTitle();

  int? getProgress();

  String? getOriginalUrl();

  Map<String?, Object?>? getCopyBackForwardList();

  void clearHistory();

  Uint8List? saveState();

  bool restoreState(Uint8List? state);

  Map<String?, Object?>? getCertificate();

  @async
  bool isSecureContext();

  void clearSslPreferences();

  void clearFormData();

  @async
  String? evaluateJavascript(
    String source,
    Map<String?, Object?>? contentWorld,
  );

  @async
  String? callAsyncJavaScript(
    String functionBody,
    Map<String?, Object?> arguments,
    Map<String?, Object?>? contentWorld,
  );

  void injectJavascriptFileFromUrl(
    String urlFile,
    Map<String?, Object?>? scriptHtmlTagAttributes,
  );

  void injectCSSCode(String source);

  void injectCSSFileFromUrl(
    String urlFile,
    Map<String?, Object?>? cssLinkHtmlTagAttributes,
  );

  void addUserScript(Map<String?, Object?> userScript);

  void removeUserScript(Map<String?, Object?> userScript, int index);

  void removeUserScriptsByGroupName(String groupName);

  void removeAllUserScripts();

  Map<String?, Object?>? createWebMessageChannel();

  void addWebMessageListener(Map<String?, Object?> webMessageListener);

  void postWebMessage(Map<String?, Object?> message, String targetOrigin);

  void setContextMenu(Map<String?, Object?>? contextMenu);

  AndroidRequestFocusNodeHrefResult? requestFocusNodeHref();

  AndroidRequestImageRefResult? requestImageRef();

  AndroidHitTestResult? getHitTestResult();

  @async
  String? getSelectedText();

  void scrollTo(int x, int y, bool animated);

  void scrollBy(int x, int y, bool animated);

  int? getScrollX();

  int? getScrollY();

  int? getContentHeight();

  @async
  int? getContentWidth();

  bool canScrollVertically();

  bool canScrollHorizontally();

  void zoomBy(double zoomFactor);

  bool zoomIn();

  bool zoomOut();

  double? getZoomScale();

  bool pageUp(bool top);

  bool pageDown(bool bottom);

  void pause();

  void resume();

  void pauseTimers();

  void resumeTimers();

  @async
  Uint8List? takeScreenshot(Map<String?, Object?>? screenshotConfiguration);

  String? printCurrentPage(Map<String?, Object?>? settings);

  @async
  String? saveWebArchive(String filePath, bool autoname);

  void clearFocus();

  bool requestFocus(
    int? direction,
    Map<String?, Object?>? previouslyFocusedRect,
  );

  void showInputMethod();

  void hideInputMethod();

  bool isInFullscreen();

  Map<String?, Object?>? getSettings();

  void setSettings(Map<String?, Object?> settings);

  @async
  bool startSafeBrowsing();
}
