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

/// The `WebResourceError` of `onReceivedError`: the native error code and its
/// description.
class AndroidWebResourceError {
  AndroidWebResourceError({required this.type, this.description});

  int type;
  String? description;
}

/// The reply of `onJsAlert`. [action] is the native value of
/// `JsAlertResponseAction`.
class AndroidJsAlertResponse {
  AndroidJsAlertResponse({
    required this.message,
    required this.confirmButtonTitle,
    required this.handledByClient,
    this.action,
  });

  String message;
  String confirmButtonTitle;
  bool handledByClient;
  int? action;
}

/// The reply of `onJsConfirm`. [action] is the native value of
/// `JsConfirmResponseAction`.
class AndroidJsConfirmResponse {
  AndroidJsConfirmResponse({
    required this.message,
    required this.confirmButtonTitle,
    required this.cancelButtonTitle,
    required this.handledByClient,
    this.action,
  });

  String message;
  String confirmButtonTitle;
  String cancelButtonTitle;
  bool handledByClient;
  int? action;
}

/// The reply of `onJsPrompt`. [action] is the native value of
/// `JsPromptResponseAction`.
class AndroidJsPromptResponse {
  AndroidJsPromptResponse({
    required this.message,
    required this.defaultValue,
    required this.confirmButtonTitle,
    required this.cancelButtonTitle,
    required this.handledByClient,
    this.value,
    this.action,
  });

  String message;
  String defaultValue;
  String confirmButtonTitle;
  String cancelButtonTitle;
  bool handledByClient;
  String? value;
  int? action;
}

/// The reply of `onJsBeforeUnload`. [action] is the native value of
/// `JsBeforeUnloadResponseAction`.
class AndroidJsBeforeUnloadResponse {
  AndroidJsBeforeUnloadResponse({
    required this.message,
    required this.confirmButtonTitle,
    required this.cancelButtonTitle,
    required this.handledByClient,
    this.action,
  });

  String message;
  String confirmButtonTitle;
  String cancelButtonTitle;
  bool handledByClient;
  int? action;
}

/// The reply of `onGeolocationPermissionsShowPrompt`.
class AndroidGeolocationPermissionShowPromptResponse {
  AndroidGeolocationPermissionShowPromptResponse({
    required this.origin,
    required this.allow,
    required this.retain,
  });

  String origin;
  bool allow;
  bool retain;
}

/// The reply of `onPermissionRequest`: the native resources (the Android
/// `PermissionRequest` resource strings) and the native value of
/// `PermissionResponseAction`.
class AndroidPermissionResponse {
  AndroidPermissionResponse({required this.resources, this.action});

  List<String?> resources;
  int? action;
}

/// The reply of `onReceivedHttpAuthRequest`. [action] is the native value of
/// `HttpAuthResponseAction`.
class AndroidHttpAuthResponse {
  AndroidHttpAuthResponse({
    required this.username,
    required this.password,
    required this.permanentPersistence,
    this.action,
  });

  String username;
  String password;
  bool permanentPersistence;
  int? action;
}

/// The reply of `onReceivedServerTrustAuthRequest`. [action] is the native
/// value of `ServerTrustAuthResponseAction`.
class AndroidServerTrustAuthResponse {
  AndroidServerTrustAuthResponse({this.action});

  int? action;
}

/// The reply of `onReceivedClientCertRequest`. [action] is the native value of
/// `ClientCertResponseAction`.
class AndroidClientCertResponse {
  AndroidClientCertResponse({
    required this.certificatePath,
    this.certificatePassword,
    this.keyStoreType,
    this.action,
  });

  String certificatePath;
  String? certificatePassword;
  String? keyStoreType;
  int? action;
}

/// The reply of `onSafeBrowsingHit`. [action] is the native value of
/// `SafeBrowsingResponseAction`.
class AndroidSafeBrowsingResponse {
  AndroidSafeBrowsingResponse({required this.report, this.action});

  bool report;
  int? action;
}

/// The data of a call from a JavaScript handler: [args] is the JSON text of
/// the arguments, decoded by Dart.
class AndroidJavaScriptHandlerFunctionData {
  AndroidJavaScriptHandlerFunctionData({
    required this.origin,
    required this.requestUrl,
    required this.isMainFrame,
    required this.args,
  });

  String origin;
  String requestUrl;
  bool isMainFrame;
  String args;
}

/// The reply of `onLoadResourceWithCustomScheme`.
class AndroidCustomSchemeResponse {
  AndroidCustomSchemeResponse({
    required this.data,
    required this.contentType,
    required this.contentEncoding,
  });

  Uint8List data;
  String contentType;
  String contentEncoding;
}

/// The reply of `onShowFileChooser`. When [handledByClient] is false Java runs
/// the default file chooser; otherwise [filePaths] are the chosen files (null
/// cancels the chooser).
class AndroidShowFileChooserResponse {
  AndroidShowFileChooserResponse({
    required this.handledByClient,
    this.filePaths,
  });

  bool handledByClient;
  List<String?>? filePaths;
}

/// Commands of one WebView (Dart to Java).
///
/// `messageChannelSuffix` is the old channel name without the
/// `com.pichillilorenzo/` prefix: `flutter_inappwebview_<id>` for an
/// `InAppWebView` or a headless WebView and `flutter_inappbrowser_<id>` for the
/// WebView of an `InAppBrowser`, so a browser and a WebView with the same id
/// never collide. The events of the WebView are in [InAppWebViewFlutterApi].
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

/// Events of one WebView (Java to Dart), with the same
/// `messageChannelSuffix` as [InAppWebViewHostApi].
///
/// Part A (notifications): none of these waits for a reply, except that Dart
/// awaits the `onDownloadStarting` callback. The request, response and download
/// maps keep the old keys that the platform interface parses with `fromMap`
/// until slice 4f types them.
@FlutterApi()
abstract class InAppWebViewFlutterApi {
  void onLoadStart(String? url);

  void onLoadStop(String? url);

  void onProgressChanged(int progress);

  void onTitleChanged(String? title);

  void onUpdateVisitedHistory(String? url, bool isReload);

  void onPageCommitVisible(String? url);

  void onReceivedError(
    Map<String?, Object?> request,
    AndroidWebResourceError error,
  );

  void onReceivedHttpError(
    Map<String?, Object?> request,
    Map<String?, Object?> errorResponse,
  );

  void onConsoleMessage(String? message, int messageLevel);

  void onScrollChanged(int x, int y);

  void onOverScrolled(int x, int y, bool clampedX, bool clampedY);

  void onZoomScaleChanged(double oldScale, double newScale);

  void onReceivedIcon(Uint8List icon);

  void onReceivedTouchIconUrl(String url, bool precomposed);

  void onLongPressHitTestResult(AndroidHitTestResult hitTestResult);

  void onEnterFullscreen();

  void onExitFullscreen();

  void onRequestFocus();

  void onCloseWindow();

  void onGeolocationPermissionsHidePrompt();

  void onPermissionRequestCanceled(String origin, List<String?> resources);

  void onReceivedLoginRequest(String? realm, String? account, String? args);

  void onRenderProcessGone(bool didCrash, int rendererPriorityAtExit);

  @async
  void onDownloadStarting(Map<String?, Object?> downloadStartRequest);

  /// Deprecated WebView-level find event; Dart ignores it (the
  /// `FindInteractionController` has its own event).
  void onFindResultReceived(
    int activeMatchOrdinal,
    int numberOfMatches,
    bool isDoneCounting,
  );

  // Part B (events with a reply, delivered without blocking the WebView). Java
  // handles a missing Dart registration (`channel-error`) and a null reply
  // with the default behaviour of each event, like the old
  // `notImplemented`/null path. The navigation action, create window action
  // and challenge maps keep the old keys that the platform interface parses
  // with `fromMap` until slice 4f types them.

  @async
  AndroidJsAlertResponse? onJsAlert(
    String? url,
    String? message,
    bool? isMainFrame,
  );

  @async
  AndroidJsConfirmResponse? onJsConfirm(
    String? url,
    String? message,
    bool? isMainFrame,
  );

  @async
  AndroidJsPromptResponse? onJsPrompt(
    String? url,
    String? message,
    String? defaultValue,
    bool? isMainFrame,
  );

  @async
  AndroidJsBeforeUnloadResponse? onJsBeforeUnload(String? url, String? message);

  @async
  bool? onCreateWindow(Map<String?, Object?> createWindowAction);

  @async
  AndroidGeolocationPermissionShowPromptResponse?
  onGeolocationPermissionsShowPrompt(String origin);

  @async
  AndroidPermissionResponse? onPermissionRequest(
    String origin,
    List<String?> resources,
  );

  /// The reply is the native value of `NavigationActionPolicy`.
  @async
  int? shouldOverrideUrlLoading(Map<String?, Object?> navigationAction);

  @async
  AndroidHttpAuthResponse? onReceivedHttpAuthRequest(
    Map<String?, Object?> challenge,
  );

  @async
  AndroidServerTrustAuthResponse? onReceivedServerTrustAuthRequest(
    Map<String?, Object?> challenge,
  );

  @async
  AndroidClientCertResponse? onReceivedClientCertRequest(
    Map<String?, Object?> challenge,
  );

  @async
  AndroidSafeBrowsingResponse? onSafeBrowsingHit(String url, int threatType);

  /// The reply is the native value of `FormResubmissionAction`.
  @async
  int? onFormResubmission(String? url);

  /// The reply is the native value of `WebViewRenderProcessAction`.
  @async
  int? onRenderProcessUnresponsive(String? url);

  /// The reply is the native value of `WebViewRenderProcessAction`.
  @async
  int? onRenderProcessResponsive(String? url);

  /// [printJobId] is the id of the `PrintJobController` created for the
  /// request. The reply tells whether Dart handled the print job.
  @async
  bool? onPrintRequest(String? url, String? printJobId);

  /// The reply is the JSON text of the handler result, spliced as it is into
  /// the JavaScript promise resolution.
  @async
  String? onCallJsHandler(
    String handlerName,
    AndroidJavaScriptHandlerFunctionData data,
  );

  // Part C (request interception, context menu and file chooser). The request
  // and response maps keep the old keys that the platform interface parses with
  // `fromMap` until slice 4f types them.

  /// The reply is the `WebResourceResponse` map. Java calls this from the
  /// WebView IO thread and blocks it until the reply (or an error) arrives; a
  /// null reply or an error lets the request continue.
  @async
  Map<String?, Object?>? shouldInterceptRequest(
    Map<String?, Object?> request,
  );

  /// Like [shouldInterceptRequest] for the schemes of `resourceCustomSchemes`.
  @async
  AndroidCustomSchemeResponse? onLoadResourceWithCustomScheme(
    Map<String?, Object?> request,
  );

  void onCreateContextMenu(AndroidHitTestResult hitTestResult);

  void onHideContextMenu();

  /// [id] and [androidId] are the native menu item id.
  void onContextMenuActionItemClicked(int id, int androidId, String? title);

  /// [request] has `mode`, `acceptTypes`, `isCaptureEnabled`, `title` and
  /// `filenameHint`. A null reply opens the default file chooser.
  @async
  AndroidShowFileChooserResponse? onShowFileChooser(
    Map<String?, Object?> request,
  );
}
