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

/// A `WebResourceRequest` (`onReceivedError`, `onReceivedHttpError`,
/// `shouldInterceptRequest` and `onLoadResourceWithCustomScheme`). [url] is
/// never null in practice; it is nullable on the wire only so that a null from
/// a legacy WebView callback fails in Dart (like the old map did) and not while
/// Java builds the message.
class AndroidWebResourceRequest {
  AndroidWebResourceRequest({
    this.url,
    this.headers,
    required this.isRedirect,
    required this.hasGesture,
    required this.isForMainFrame,
    this.method,
  });

  String? url;
  Map<String?, String?>? headers;
  bool isRedirect;
  bool hasGesture;
  bool isForMainFrame;
  String? method;
}

/// A `WebResourceResponse`: the `errorResponse` of `onReceivedHttpError` and the
/// reply of `shouldInterceptRequest`.
class AndroidWebResourceResponse {
  AndroidWebResourceResponse({
    this.contentType,
    this.contentEncoding,
    this.statusCode,
    this.reasonPhrase,
    this.headers,
    this.data,
  });

  String? contentType;
  String? contentEncoding;
  int? statusCode;
  String? reasonPhrase;
  Map<String?, String?>? headers;
  Uint8List? data;
}

/// The `DownloadStartRequest` of `onDownloadStarting`. The Android
/// `DownloadListener` may pass a null user agent, content disposition or MIME
/// type, like the old map did.
class AndroidDownloadStartRequest {
  AndroidDownloadStartRequest({
    required this.url,
    this.userAgent,
    this.contentDisposition,
    this.mimeType,
    required this.contentLength,
    this.suggestedFilename,
    this.textEncodingName,
  });

  String url;
  String? userAgent;
  String? contentDisposition;
  String? mimeType;
  int contentLength;
  String? suggestedFilename;
  String? textEncodingName;
}

/// The `NavigationAction` of `shouldOverrideUrlLoading`. The iOS only fields
/// (`navigationType`, frames, `shouldPerformDownload`) were always null on
/// Android and are not sent.
class AndroidNavigationAction {
  AndroidNavigationAction({
    required this.request,
    required this.isForMainFrame,
    required this.hasGesture,
    required this.isRedirect,
  });

  AndroidURLRequest request;
  bool isForMainFrame;
  bool hasGesture;
  bool isRedirect;
}

/// The `CreateWindowAction` of `onCreateWindow` (a [AndroidNavigationAction]
/// with the new window). `windowFeatures` was always null on Android.
class AndroidCreateWindowAction {
  AndroidCreateWindowAction({
    required this.request,
    required this.isForMainFrame,
    required this.hasGesture,
    required this.isRedirect,
    required this.windowId,
    required this.isDialog,
  });

  AndroidURLRequest request;
  bool isForMainFrame;
  bool hasGesture;
  bool isRedirect;
  int windowId;
  bool isDialog;
}

/// The `SslError` of a protection space: the native error code (null when
/// negative) and its message.
class AndroidSslError {
  AndroidSslError({this.code, this.message});

  int? code;
  String? message;
}

/// The `URLProtectionSpace` of an authentication challenge. The iOS only fields
/// were always null on Android and are not sent.
class AndroidURLProtectionSpace {
  AndroidURLProtectionSpace({
    this.host,
    this.protocol,
    this.realm,
    this.port,
    this.sslCertificate,
    this.sslError,
  });

  String? host;
  String? protocol;
  String? realm;
  int? port;
  AndroidSslCertificate? sslCertificate;
  AndroidSslError? sslError;
}

/// The proposed `URLCredential` of an HTTP authentication challenge.
class AndroidURLCredential {
  AndroidURLCredential({this.username, this.password});

  String? username;
  String? password;
}

/// The challenge of `onReceivedHttpAuthRequest`.
class AndroidHttpAuthenticationChallenge {
  AndroidHttpAuthenticationChallenge({
    required this.protectionSpace,
    required this.previousFailureCount,
    this.proposedCredential,
  });

  AndroidURLProtectionSpace protectionSpace;
  int previousFailureCount;
  AndroidURLCredential? proposedCredential;
}

/// The challenge of `onReceivedServerTrustAuthRequest`.
class AndroidServerTrustChallenge {
  AndroidServerTrustChallenge({required this.protectionSpace});

  AndroidURLProtectionSpace protectionSpace;
}

/// The challenge of `onReceivedClientCertRequest`: [principals] are the names
/// of the acceptable certificate issuers.
class AndroidClientCertChallenge {
  AndroidClientCertChallenge({
    required this.protectionSpace,
    this.principals,
    this.keyTypes,
  });

  AndroidURLProtectionSpace protectionSpace;
  List<String?>? principals;
  List<String?>? keyTypes;
}

/// The `ShowFileChooserRequest` of `onShowFileChooser`. [mode] is the native
/// value of `ShowFileChooserRequestMode`.
class AndroidShowFileChooserRequest {
  AndroidShowFileChooserRequest({
    required this.mode,
    required this.acceptTypes,
    required this.isCaptureEnabled,
    this.title,
    this.filenameHint,
  });

  int mode;
  List<String?> acceptTypes;
  bool isCaptureEnabled;
  String? title;
  String? filenameHint;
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

/// The `name` of a `ContentWorld`.
class AndroidContentWorld {
  AndroidContentWorld({required this.name});

  String name;
}

/// A `UserScript`. [injectionTime] is the native value of
/// `UserScriptInjectionTime`. `iosForMainFrameOnly` is not sent: only
/// [forMainFrameOnly] is read.
class AndroidUserScript {
  AndroidUserScript({
    this.groupName,
    required this.source,
    required this.injectionTime,
    required this.contentWorld,
    required this.allowedOriginRules,
    required this.forMainFrameOnly,
  });

  String? groupName;
  String source;
  int injectionTime;
  AndroidContentWorld contentWorld;
  List<String> allowedOriginRules;
  bool forMainFrameOnly;
}

/// The attributes of the `<script>` tag created by
/// `injectJavascriptFileFromUrl`. [crossOrigin] and [referrerPolicy] are the
/// native (string) values of `CrossOrigin` and `ReferrerPolicy`. `onLoad` and
/// `onError` stay in Dart.
class AndroidScriptHtmlTagAttributes {
  AndroidScriptHtmlTagAttributes({
    this.async,
    this.crossOrigin,
    this.defer,
    this.id,
    this.integrity,
    this.noModule,
    this.nonce,
    this.referrerPolicy,
    required this.type,
  });

  bool? async;
  String? crossOrigin;
  bool? defer;
  String? id;
  String? integrity;
  bool? noModule;
  String? nonce;
  String? referrerPolicy;
  String type;
}

/// The attributes of the `<link>` tag created by `injectCSSFileFromUrl`.
/// [crossOrigin] and [referrerPolicy] are the native (string) values of
/// `CrossOrigin` and `ReferrerPolicy`.
class AndroidCSSLinkHtmlTagAttributes {
  AndroidCSSLinkHtmlTagAttributes({
    this.alternate,
    this.crossOrigin,
    this.disabled,
    this.id,
    this.integrity,
    this.media,
    this.referrerPolicy,
    this.title,
  });

  bool? alternate;
  String? crossOrigin;
  bool? disabled;
  String? id;
  String? integrity;
  String? media;
  String? referrerPolicy;
  String? title;
}

/// An item of the back/forward list (`WebHistoryItem`).
class AndroidWebHistoryItem {
  AndroidWebHistoryItem({
    this.index,
    this.offset,
    this.originalUrl,
    this.title,
    this.url,
  });

  int? index;
  int? offset;
  String? originalUrl;
  String? title;
  String? url;
}

/// The result of `getCopyBackForwardList` (`WebHistory`).
class AndroidWebHistory {
  AndroidWebHistory({this.list, this.currentIndex});

  List<AndroidWebHistoryItem>? list;
  int? currentIndex;
}

/// The distinguished name of an `SslCertificate` (`SslCertificateDName`).
class AndroidSslCertificateDName {
  AndroidSslCertificateDName({this.cName, this.dName, this.oName, this.uName});

  String? cName;
  String? dName;
  String? oName;
  String? uName;
}

/// The result of `getCertificate`. The dates are milliseconds since the epoch
/// and [x509Certificate] is the DER encoding of the certificate.
class AndroidSslCertificate {
  AndroidSslCertificate({
    this.issuedBy,
    this.issuedTo,
    this.validNotAfterDate,
    this.validNotBeforeDate,
    this.x509Certificate,
  });

  AndroidSslCertificateDName? issuedBy;
  AndroidSslCertificateDName? issuedTo;
  int? validNotAfterDate;
  int? validNotBeforeDate;
  Uint8List? x509Certificate;
}

/// The result of `createWebMessageChannel`: the [id] of the new channel, also
/// the `messageChannelSuffix` of `WebMessageChannelHostApi`.
class AndroidWebMessageChannelInfo {
  AndroidWebMessageChannelInfo({required this.id});

  String id;
}

/// A `WebMessageListener` to add: [id] is the `messageChannelSuffix` of
/// `WebMessageListenerHostApi`.
class AndroidWebMessageListenerParams {
  AndroidWebMessageListenerParams({
    required this.id,
    required this.jsObjectName,
    required this.allowedOriginRules,
  });

  String id;
  String jsObjectName;
  List<String> allowedOriginRules;
}

/// A port transferred with a message: [index] of the port inside the channel
/// [webMessageChannelId].
class AndroidWebMessagePortRef {
  AndroidWebMessagePortRef({
    required this.index,
    required this.webMessageChannelId,
  });

  int index;
  String webMessageChannelId;
}

/// The `WebMessage` of `postWebMessage`. [type] is the native value of
/// `WebMessageType` (0 string, 1 array buffer). A string message carries
/// [data]; an array buffer message carries [arrayBuffer].
class AndroidWebMessage {
  AndroidWebMessage({
    this.data,
    this.arrayBuffer,
    required this.type,
    required this.ports,
  });

  String? data;
  Uint8List? arrayBuffer;
  int type;
  List<AndroidWebMessagePortRef> ports;
}

/// An item of the `ContextMenu`. [id] is the native menu item id; [androidId]
/// and [iosId] are the deprecated aliases that the old map also carried.
class AndroidContextMenuItem {
  AndroidContextMenuItem({
    required this.id,
    required this.title,
    this.androidId,
    this.iosId,
  });

  int id;
  String title;
  int? androidId;
  String? iosId;
}

/// The `ContextMenuSettings`.
class AndroidContextMenuSettings {
  AndroidContextMenuSettings({required this.hideDefaultSystemContextMenuItems});

  bool hideDefaultSystemContextMenuItems;
}

/// The `ContextMenu` data that Java reads (the Dart callbacks stay in Dart).
class AndroidContextMenu {
  AndroidContextMenu({required this.menuItems, this.settings});

  List<AndroidContextMenuItem> menuItems;
  AndroidContextMenuSettings? settings;
}

/// An `InAppWebViewRect`.
class AndroidRect {
  AndroidRect({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  double x;
  double y;
  double width;
  double height;
}

/// A `ScreenshotConfiguration`. [compressFormat] is the native (string) value
/// of `CompressFormat`. [afterScreenUpdates] is iOS only and ignored by Java.
class AndroidScreenshotConfiguration {
  AndroidScreenshotConfiguration({
    this.rect,
    this.snapshotWidth,
    required this.compressFormat,
    required this.quality,
    required this.afterScreenUpdates,
  });

  AndroidRect? rect;
  double? snapshotWidth;
  String compressFormat;
  int quality;
  bool afterScreenUpdates;
}

/// Commands of one WebView (Dart to Java).
///
/// `messageChannelSuffix` is the old channel name without the
/// `com.pichillilorenzo/` prefix: `flutter_inappwebview_<id>` for an
/// `InAppWebView` or a headless WebView and `flutter_inappbrowser_<id>` for the
/// WebView of an `InAppBrowser`, so a browser and a WebView with the same id
/// never collide. The events of the WebView are in [InAppWebViewFlutterApi].
///
/// The command payloads are typed (`AndroidUserScript`, `AndroidContentWorld`,
/// `AndroidWebMessage`, ...); Dart converts them from and to the platform
/// interface types. Three maps stay untyped: the WebView settings and the print
/// settings (see below), and the `arguments` of [callAsyncJavaScript], whose
/// values are whatever the app passes to the function. Java restores their ints
/// with `PigeonValues`.
///
/// [evaluateJavascript] and [callAsyncJavaScript] return the raw string that
/// the WebView produced (a JSON text); Dart decodes it as it always did.
///
/// The WebView settings (`getSettings`/`setSettings`) and the print settings
/// stay untyped maps by design: they mirror the `PlatformView` creation params
/// (a `StandardMessageCodec` map by Flutter design) and the ~100-key settings
/// classes, whose typed shape will be decided together with iOS.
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

  AndroidWebHistory? getCopyBackForwardList();

  void clearHistory();

  Uint8List? saveState();

  bool restoreState(Uint8List? state);

  AndroidSslCertificate? getCertificate();

  @async
  bool isSecureContext();

  void clearSslPreferences();

  void clearFormData();

  @async
  String? evaluateJavascript(String source, AndroidContentWorld? contentWorld);

  /// [arguments] stays an untyped map: its values are whatever the app passes
  /// to the function.
  @async
  String? callAsyncJavaScript(
    String functionBody,
    Map<String?, Object?> arguments,
    AndroidContentWorld? contentWorld,
  );

  void injectJavascriptFileFromUrl(
    String urlFile,
    AndroidScriptHtmlTagAttributes? scriptHtmlTagAttributes,
  );

  void injectCSSCode(String source);

  void injectCSSFileFromUrl(
    String urlFile,
    AndroidCSSLinkHtmlTagAttributes? cssLinkHtmlTagAttributes,
  );

  void addUserScript(AndroidUserScript userScript);

  void removeUserScript(AndroidUserScript userScript, int index);

  void removeUserScriptsByGroupName(String groupName);

  void removeAllUserScripts();

  AndroidWebMessageChannelInfo? createWebMessageChannel();

  void addWebMessageListener(
    AndroidWebMessageListenerParams webMessageListener,
  );

  void postWebMessage(AndroidWebMessage message, String targetOrigin);

  void setContextMenu(AndroidContextMenu? contextMenu);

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
  Uint8List? takeScreenshot(
    AndroidScreenshotConfiguration? screenshotConfiguration,
  );

  String? printCurrentPage(Map<String?, Object?>? settings);

  @async
  String? saveWebArchive(String filePath, bool autoname);

  void clearFocus();

  bool requestFocus(int? direction, AndroidRect? previouslyFocusedRect);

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
/// awaits the `onDownloadStarting` callback. The request, response, download,
/// navigation and challenge payloads are typed (`AndroidWebResourceRequest`,
/// `AndroidNavigationAction`, ...); Dart converts them to the platform
/// interface types.
@FlutterApi()
abstract class InAppWebViewFlutterApi {
  void onLoadStart(String? url);

  void onLoadStop(String? url);

  void onProgressChanged(int progress);

  void onTitleChanged(String? title);

  void onUpdateVisitedHistory(String? url, bool isReload);

  void onPageCommitVisible(String? url);

  void onReceivedError(
    AndroidWebResourceRequest request,
    AndroidWebResourceError error,
  );

  void onReceivedHttpError(
    AndroidWebResourceRequest request,
    AndroidWebResourceResponse errorResponse,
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
  void onDownloadStarting(AndroidDownloadStartRequest downloadStartRequest);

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
  // `notImplemented`/null path.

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
  bool? onCreateWindow(AndroidCreateWindowAction createWindowAction);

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
  int? shouldOverrideUrlLoading(AndroidNavigationAction navigationAction);

  @async
  AndroidHttpAuthResponse? onReceivedHttpAuthRequest(
    AndroidHttpAuthenticationChallenge challenge,
  );

  @async
  AndroidServerTrustAuthResponse? onReceivedServerTrustAuthRequest(
    AndroidServerTrustChallenge challenge,
  );

  @async
  AndroidClientCertResponse? onReceivedClientCertRequest(
    AndroidClientCertChallenge challenge,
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

  // Part C (request interception, context menu and file chooser).

  /// The reply is the `WebResourceResponse`. Java calls this from the
  /// WebView IO thread and blocks it until the reply (or an error) arrives; a
  /// null reply or an error lets the request continue.
  @async
  AndroidWebResourceResponse? shouldInterceptRequest(
    AndroidWebResourceRequest request,
  );

  /// Like [shouldInterceptRequest] for the schemes of `resourceCustomSchemes`.
  @async
  AndroidCustomSchemeResponse? onLoadResourceWithCustomScheme(
    AndroidWebResourceRequest request,
  );

  void onCreateContextMenu(AndroidHitTestResult hitTestResult);

  void onHideContextMenu();

  /// [id] and [androidId] are the native menu item id.
  void onContextMenuActionItemClicked(int id, int androidId, String? title);

  /// A null reply opens the default file chooser.
  @async
  AndroidShowFileChooserResponse? onShowFileChooser(
    AndroidShowFileChooserRequest request,
  );
}
