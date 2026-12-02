import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_ios',
    dartOut: 'lib/src/web_message/web_message_api.g.dart',
    swiftOut: 'ios/flutter_inappwebview_ios/Sources/flutter_inappwebview_ios/InAppWebView/WebMessage/WebMessageApi.g.swift',
  ),
)
sealed class WebMessagePayload {}

class WebMessageText extends WebMessagePayload {
  WebMessageText({this.value});

  String? value;
}

class WebMessageBytes extends WebMessagePayload {
  WebMessageBytes({required this.value});

  Uint8List value;
}

class WebMessagePortReference {
  WebMessagePortReference({required this.channelId, required this.index});

  String channelId;
  int index;
}

class WebMessageData {
  WebMessageData({required this.payload, required this.ports});

  WebMessagePayload payload;
  List<WebMessagePortReference> ports;
}

class WebMessageListenerRegistration {
  WebMessageListenerRegistration({
    required this.id,
    required this.jsObjectName,
    required this.allowedOriginRules,
  });

  String id;
  String jsObjectName;
  List<String> allowedOriginRules;
}

@HostApi()
abstract class WebMessageHostApi {
  @asyncCallback
  String? createWebMessageChannel();

  @asyncCallback
  void postWebMessage(WebMessageData message, String? targetOrigin);

  void addWebMessageListener(WebMessageListenerRegistration registration);
}

@HostApi()
abstract class WebMessagePortHostApi {
  @asyncCallback
  void setWebMessageCallback(int index);

  @asyncCallback
  void postMessage(int index, WebMessageData message);

  @asyncCallback
  void close(int index);
}

@FlutterApi()
abstract class WebMessageFlutterApi {
  @asyncCallback
  void onMessage(int index, WebMessagePayload payload);
}

@HostApi()
abstract class WebMessageListenerHostApi {
  @asyncCallback
  void postReply(String? replyTarget, WebMessagePayload payload);
}

@FlutterApi()
abstract class WebMessageListenerFlutterApi {
  @asyncCallback
  void onPostMessage(WebMessagePayload payload, String? sourceOrigin, bool isMainFrame, String replyTarget);
}

class JavaScriptHandlerRequest {
  JavaScriptHandlerRequest({
    required this.handlerName,
    required this.argumentsJson,
    required this.isMainFrame,
    this.origin,
    this.requestUrl,
  });

  String handlerName;
  String argumentsJson;
  bool isMainFrame;
  String? origin;
  String? requestUrl;
}

sealed class JavaScriptHandlerReply {}

class JavaScriptHandlerResult extends JavaScriptHandlerReply {
  JavaScriptHandlerResult({required this.json});

  String json;
}

class JavaScriptHandlerFailure extends JavaScriptHandlerReply {
  JavaScriptHandlerFailure({required this.message});

  String message;
}

@FlutterApi()
abstract class JavaScriptBridgeFlutterApi {
  @asyncCallback
  JavaScriptHandlerReply callHandler(JavaScriptHandlerRequest request);
}

class JavaScriptExecutionResult {
  JavaScriptExecutionResult({this.value, this.error});

  Object? value;
  String? error;
}

class JavaScriptFileAttributes {
  JavaScriptFileAttributes({
    this.type,
    this.id,
    this.isAsync,
    this.deferScript,
    this.crossOrigin,
    this.integrity,
    this.noModule,
    this.nonce,
    this.referrerPolicy,
  });

  String? type;
  String? id;
  bool? isAsync;
  bool? deferScript;
  String? crossOrigin;
  String? integrity;
  bool? noModule;
  String? nonce;
  String? referrerPolicy;
}

enum JavaScriptUserScriptTime { documentStart, documentEnd }

class JavaScriptUserScript {
  JavaScriptUserScript({
    required this.source,
    required this.injectionTime,
    required this.forMainFrameOnly,
    required this.contentWorldName,
    required this.allowedOriginRules,
    this.groupName,
  });

  String source;
  JavaScriptUserScriptTime injectionTime;
  bool forMainFrameOnly;
  String contentWorldName;
  List<String> allowedOriginRules;
  String? groupName;
}

@HostApi()
abstract class JavaScriptExecutionHostApi {
  @asyncCallback
  JavaScriptExecutionResult? evaluateJavascript(String source, String? contentWorldName);

  @asyncCallback
  JavaScriptExecutionResult? callAsyncJavaScript(
    String functionBody,
    Map<String, Object?> arguments,
    String? contentWorldName,
  );

  @asyncCallback
  void injectJavascriptFileFromUrl(String url, JavaScriptFileAttributes? attributes, String? callbackId);

  void addUserScript(JavaScriptUserScript script);

  void removeUserScript(JavaScriptUserScriptTime injectionTime, int index);

  void removeUserScriptsByGroupName(String groupName);

  void removeAllUserScripts();
}

@HostApi()
abstract class JavaScriptBridgeConfigurationHostApi {
  void setJavaScriptBridgeName(String bridgeName);

  String getJavaScriptBridgeName();
}

class CSSLinkAttributes {
  CSSLinkAttributes({
    this.id,
    this.media,
    this.crossOrigin,
    this.integrity,
    this.referrerPolicy,
    this.disabled,
    this.alternate,
    this.title,
  });

  String? id;
  String? media;
  String? crossOrigin;
  String? integrity;
  String? referrerPolicy;
  bool? disabled;
  bool? alternate;
  String? title;
}

@HostApi()
abstract class WebViewConfigurationHostApi {
  void setSettings(Map<String, Object?> settings);

  Map<String, Object?>? getSettings();

  void injectCSSCode(String source);

  void injectCSSFileFromUrl(String urlFile, CSSLinkAttributes? attributes);
}

@HostApi()
abstract class WebViewViewportHostApi {
  void scrollTo(int x, int y, bool animated);

  void scrollBy(int x, int y, bool animated);

  int? getScrollX();

  int? getScrollY();

  bool canScrollVertically();

  bool canScrollHorizontally();

  int? getContentHeight();

  int? getContentWidth();

  void zoomBy(double zoomFactor, bool animated);

  double? getZoomScale();
}

@FlutterApi()
abstract class WebViewViewportFlutterApi {
  @asyncCallback
  void onScrollChanged(int x, int y);

  @asyncCallback
  void onOverScrolled(int x, int y, bool clampedX, bool clampedY);

  @asyncCallback
  void onZoomScaleChanged(double oldScale, double newScale);

  @asyncCallback
  void onContentSizeChanged(double oldWidth, double oldHeight, double newWidth, double newHeight);
}

enum WebViewNavigationPolicy { cancel, allow, download }

enum WebViewLoadEvent { started, stopped }

class WebViewNavigationRequest {
  WebViewNavigationRequest({
    this.allowsCellularAccess,
    this.allowsConstrainedNetworkAccess,
    this.allowsExpensiveNetworkAccess,
    this.httpShouldHandleCookies,
    this.httpShouldUsePipelining,
    this.timeoutInterval,
    this.assumesHttp3Capable,
    this.url,
    this.method,
    this.headers,
    this.body,
    this.cachePolicy,
    this.networkServiceType,
    this.mainDocumentUrl,
    this.attribution,
  });

  String? url;
  String? method;
  Map<String, String>? headers;
  Uint8List? body;
  bool? allowsCellularAccess;
  bool? allowsConstrainedNetworkAccess;
  bool? allowsExpensiveNetworkAccess;
  int? cachePolicy;
  bool? httpShouldHandleCookies;
  bool? httpShouldUsePipelining;
  int? networkServiceType;
  double? timeoutInterval;
  String? mainDocumentUrl;
  bool? assumesHttp3Capable;
  int? attribution;
}

class WebViewSimulatedResponse {
  WebViewSimulatedResponse({this.url, this.mimeType, this.expectedContentLength, this.textEncodingName});

  String? url;
  String? mimeType;
  int? expectedContentLength;
  String? textEncodingName;
}

class WebViewHistoryItemData {
  WebViewHistoryItemData({
    required this.url,
    required this.originalUrl,
    required this.index,
    required this.offset,
    this.title,
  });

  String url;
  String originalUrl;
  String? title;
  int index;
  int offset;
}

class WebViewHistorySnapshot {
  WebViewHistorySnapshot({required this.currentIndex, required this.items});

  int currentIndex;
  List<WebViewHistoryItemData> items;
}

@HostApi()
abstract class WebViewNavigationHostApi {
  void loadUrl(WebViewNavigationRequest request, String? allowingReadAccessTo);

  void postUrl(String url, Uint8List postData);

  void loadData(String data, String mimeType, String encoding, String baseUrl, String? allowingReadAccessTo);

  void loadFile(String assetFilePath);

  void loadSimulatedRequest(
    WebViewNavigationRequest request,
    Uint8List data,
    WebViewSimulatedResponse? response,
  );

  void reload();

  void reloadFromOrigin();

  void goBack();

  bool canGoBack();

  void goForward();

  bool canGoForward();

  void goBackOrForward(int steps);

  bool canGoBackOrForward(int steps);

  void stopLoading();

  bool isLoading();

  WebViewHistorySnapshot? getCopyBackForwardList();

  String? getUrl();

  String? getOriginalUrl();

  String? getTitle();

  int? getProgress();

  Uint8List? saveState();

  bool restoreState(Uint8List? state);
}

class WebViewSecurityOrigin {
  WebViewSecurityOrigin({required this.host, required this.port, required this.scheme});

  String host;
  int port;
  String scheme;
}

class WebViewNavigationFrame {
  WebViewNavigationFrame({required this.isMainFrame, required this.securityOrigin, this.request});

  bool isMainFrame;
  WebViewNavigationRequest? request;
  WebViewSecurityOrigin securityOrigin;
}

class WebViewNavigationAction {
  WebViewNavigationAction({
    required this.request,
    required this.isForMainFrame,
    required this.navigationType,
    required this.sourceFrame,
    required this.shouldPerformDownload,
    this.targetFrame,
  });

  WebViewNavigationRequest request;
  bool isForMainFrame;
  int navigationType;
  WebViewNavigationFrame sourceFrame;
  WebViewNavigationFrame? targetFrame;
  bool shouldPerformDownload;
}

class WebViewNavigationResponse {
  WebViewNavigationResponse({
    required this.expectedContentLength,
    required this.isForMainFrame,
    required this.canShowMimeType,
    this.url,
    this.mimeType,
    this.suggestedFilename,
    this.textEncodingName,
    this.headers,
    this.statusCode,
  });

  String? url;
  String? mimeType;
  String? suggestedFilename;
  String? textEncodingName;
  int expectedContentLength;
  Map<String, String>? headers;
  int? statusCode;
  bool isForMainFrame;
  bool canShowMimeType;
}

class WebViewResourceRequest {
  WebViewResourceRequest({
    required this.url,
    required this.isRedirect,
    required this.hasGesture,
    required this.method,
    this.headers,
    this.isForMainFrame,
  });

  String url;
  Map<String, String>? headers;
  bool isRedirect;
  bool hasGesture;
  bool? isForMainFrame;
  String method;
}

class WebViewResourceError {
  WebViewResourceError({required this.code, required this.errorDescription});

  int code;
  String errorDescription;
}

class WebViewResourceResponse {
  WebViewResourceResponse({
    required this.contentType,
    required this.contentEncoding,
    this.data,
    this.headers,
    this.statusCode,
    this.reasonPhrase,
  });

  String contentType;
  String contentEncoding;
  Uint8List? data;
  Map<String, String>? headers;
  int? statusCode;
  String? reasonPhrase;
}

@FlutterApi()
abstract class WebViewNavigationFlutterApi {
  @asyncCallback
  WebViewNavigationPolicy? shouldOverrideUrlLoading(WebViewNavigationAction action);

  @asyncCallback
  WebViewNavigationPolicy? onNavigationResponse(WebViewNavigationResponse response);

  @asyncCallback
  void onLoadEvent(WebViewLoadEvent event, String? url);

  @asyncCallback
  void onReceivedError(WebViewResourceRequest request, WebViewResourceError error);

  @asyncCallback
  void onReceivedHttpError(WebViewResourceRequest request, WebViewResourceResponse errorResponse);

  @asyncCallback
  void onUpdateVisitedHistory(String? url, bool? isReload);

  @asyncCallback
  void onPageCommitVisible(String? url);

  @asyncCallback
  void onDidReceiveServerRedirectForProvisionalNavigation();

  @asyncCallback
  void onWebContentProcessDidTerminate();
}

class WebViewWindowFeatures {
  WebViewWindowFeatures({
    this.allowsResizing,
    this.height,
    this.menuBarVisibility,
    this.statusBarVisibility,
    this.toolbarsVisibility,
    this.width,
    this.x,
    this.y,
  });

  bool? allowsResizing;
  double? height;
  bool? menuBarVisibility;
  bool? statusBarVisibility;
  bool? toolbarsVisibility;
  double? width;
  double? x;
  double? y;
}

class WebViewNewWindowRequest {
  WebViewNewWindowRequest({
    required this.action,
    required this.windowId,
    required this.features,
    this.isDialog,
  });

  WebViewNavigationAction action;
  int windowId;
  WebViewWindowFeatures features;
  bool? isDialog;
}

class WebViewCustomSchemeResponse {
  WebViewCustomSchemeResponse({required this.data, required this.contentType, required this.contentEncoding});

  Uint8List data;
  String contentType;
  String contentEncoding;
}

class WebViewDownloadRequest {
  WebViewDownloadRequest({
    required this.url,
    required this.contentLength,
    this.userAgent,
    this.contentDisposition,
    this.mimeType,
    this.suggestedFilename,
    this.textEncodingName,
  });

  String url;
  int contentLength;
  String? userAgent;
  String? contentDisposition;
  String? mimeType;
  String? suggestedFilename;
  String? textEncodingName;
}

class WebViewJavaScriptDialogRequest {
  WebViewJavaScriptDialogRequest({
    required this.message,
    required this.isMainFrame,
    this.url,
    this.defaultValue,
  });

  String? url;
  String message;
  bool isMainFrame;
  String? defaultValue;
}

class WebViewJavaScriptDialogResponse {
  WebViewJavaScriptDialogResponse({
    required this.message,
    required this.confirmButtonTitle,
    required this.handledByClient,
    this.cancelButtonTitle,
    this.defaultValue,
    this.value,
    this.action,
  });

  String message;
  String confirmButtonTitle;
  bool handledByClient;
  String? cancelButtonTitle;
  String? defaultValue;
  String? value;
  int? action;
}

@FlutterApi()
abstract class WebViewUiFlutterApi {
  @asyncCallback
  bool? onCreateWindow(WebViewNewWindowRequest request);

  @asyncCallback
  void onCloseWindow();

  @asyncCallback
  WebViewCustomSchemeResponse? onLoadResourceWithCustomScheme(WebViewResourceRequest request);

  @asyncCallback
  void onDownloadStarting(WebViewDownloadRequest request);

  @asyncCallback
  bool? onPrintRequest(String? url, String? printJobId);

  @asyncCallback
  WebViewJavaScriptDialogResponse? onJsAlert(WebViewJavaScriptDialogRequest request);

  @asyncCallback
  WebViewJavaScriptDialogResponse? onJsConfirm(WebViewJavaScriptDialogRequest request);

  @asyncCallback
  WebViewJavaScriptDialogResponse? onJsPrompt(WebViewJavaScriptDialogRequest request);

  @asyncCallback
  void onProgressChanged(int progress);

  @asyncCallback
  void onTitleChanged(String? title);

  @asyncCallback
  void onConsoleMessage(String message, int messageLevel);

  @asyncCallback
  void onLongPressHitTestResult(WebViewHitTestResult hitTestResult);

  @asyncCallback
  void onCreateContextMenu(WebViewHitTestResult hitTestResult);

  @asyncCallback
  void onContextMenuActionItemClicked(WebViewContextMenuItemId id, String title);

  @asyncCallback
  void onHideContextMenu();

  @asyncCallback
  void onEnterFullscreen();

  @asyncCallback
  void onExitFullscreen();
}

enum WebViewPermissionResource { camera, microphone, cameraAndMicrophone, deviceOrientationAndMotion }

class WebViewPermissionRequest {
  WebViewPermissionRequest({required this.origin, required this.resources, required this.frame});

  String origin;
  List<WebViewPermissionResource> resources;
  WebViewNavigationFrame frame;
}

class WebViewProtectionSpace {
  WebViewProtectionSpace({
    required this.host,
    required this.port,
    required this.authenticationMethod,
    required this.receivesCredentialSecurely,
    this.protocolName,
    this.realm,
    this.proxyType,
    this.distinguishedNames,
    this.certificate,
    this.sslErrorCode,
    this.sslErrorMessage,
  });

  String host;
  int port;
  String authenticationMethod;
  bool receivesCredentialSecurely;
  String? protocolName;
  String? realm;
  String? proxyType;
  List<Uint8List>? distinguishedNames;
  Uint8List? certificate;
  int? sslErrorCode;
  String? sslErrorMessage;
}

class WebViewAuthFailureResponse {
  WebViewAuthFailureResponse({
    required this.expectedContentLength,
    this.mimeType,
    this.suggestedFilename,
    this.textEncodingName,
    this.url,
    this.headers,
    this.statusCode,
  });

  int expectedContentLength;
  String? mimeType;
  String? suggestedFilename;
  String? textEncodingName;
  String? url;
  Map<String, String>? headers;
  int? statusCode;
}

class WebViewAuthCredential {
  WebViewAuthCredential({
    required this.certificates,
    required this.persistence,
    this.username,
    this.password,
  });

  List<Uint8List> certificates;
  int persistence;
  String? username;
  String? password;
}

class WebViewAuthenticationChallenge {
  WebViewAuthenticationChallenge({
    required this.protectionSpace,
    required this.previousFailureCount,
    this.failureResponse,
    this.error,
    this.proposedCredential,
  });

  WebViewProtectionSpace protectionSpace;
  int previousFailureCount;
  WebViewAuthFailureResponse? failureResponse;
  String? error;
  WebViewAuthCredential? proposedCredential;
}

class WebViewHttpAuthResponse {
  WebViewHttpAuthResponse({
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

class WebViewClientCertResponse {
  WebViewClientCertResponse({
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

@FlutterApi()
abstract class WebViewSecurityFlutterApi {
  @asyncCallback
  int? onPermissionRequest(WebViewPermissionRequest request);

  @asyncCallback
  WebViewHttpAuthResponse? onReceivedHttpAuthRequest(WebViewAuthenticationChallenge challenge);

  @asyncCallback
  int? onReceivedServerTrustAuthRequest(WebViewProtectionSpace protectionSpace);

  @asyncCallback
  WebViewClientCertResponse? onReceivedClientCertRequest(WebViewProtectionSpace protectionSpace);

  @asyncCallback
  bool? shouldAllowDeprecatedTLS(WebViewAuthenticationChallenge challenge);

  @asyncCallback
  void onCameraCaptureStateChanged(int? oldState, int? newState);

  @asyncCallback
  void onMicrophoneCaptureStateChanged(int? oldState, int? newState);
}

class WebViewHitTestResult {
  WebViewHitTestResult({required this.type, this.extra});

  int type;
  String? extra;
}

sealed class WebViewContextMenuItemId {}

class WebViewContextMenuIntegerId extends WebViewContextMenuItemId {
  WebViewContextMenuIntegerId({required this.value});

  int value;
}

class WebViewContextMenuStringId extends WebViewContextMenuItemId {
  WebViewContextMenuStringId({required this.value});

  String value;
}

class WebViewFocusNode {
  WebViewFocusNode({this.url, this.title, this.src});

  String? url;
  String? title;
  String? src;
}

class WebViewImageReference {
  WebViewImageReference({this.url});

  String? url;
}

@HostApi()
abstract class WebViewOperationsHostApi {
  void clearFocus();

  bool? requestFocus();

  void setInputMethodEnabled(bool enabled);

  void hideInputMethod();

  void setContextMenu(Map<String, Object?>? contextMenu);

  @asyncCallback
  WebViewHitTestResult? getHitTestResult();

  @asyncCallback
  String? getSelectedText();

  @asyncCallback
  WebViewFocusNode? requestFocusNodeHref();

  @asyncCallback
  WebViewImageReference? requestImageRef();

  bool isInFullscreen();

  String? getMetaThemeColor();

  @asyncCallback
  Uint8List? takeScreenshot(Map<String, Object?>? configuration);

  String? printCurrentPage(Map<String, Object?>? settings);

  @asyncCallback
  Uint8List? createPdf(Map<String, Object?>? configuration);

  @asyncCallback
  Uint8List? createWebArchiveData();

  @asyncCallback
  String? saveWebArchive(String filePath, bool autoname);

  bool hasOnlySecureContent();

  @asyncCallback
  bool isSecureContext();

  Uint8List? getCertificate();

  void pauseTimers();

  void resumeTimers();

  @asyncCallback
  void pauseAllMediaPlayback();

  @asyncCallback
  void setAllMediaPlaybackSuspended(bool suspended);

  @asyncCallback
  void closeAllMediaPresentations();

  @asyncCallback
  int? requestMediaPlaybackState();

  int? getCameraCaptureState();

  @asyncCallback
  void setCameraCaptureState(int state);

  int? getMicrophoneCaptureState();

  @asyncCallback
  void setMicrophoneCaptureState(int state);
}

@HostApi()
abstract class WebViewManagerHostApi {
  @asyncCallback
  void clearAllCache(bool includeDiskFiles);

  void disposeKeepAlive(String keepAliveId);

  @asyncCallback
  String? getDefaultUserAgent();

  bool handlesURLScheme(String urlScheme);
}

sealed class InAppBrowserSource {}

class InAppBrowserUrlSource extends InAppBrowserSource {
  InAppBrowserUrlSource({required this.request});

  WebViewNavigationRequest request;
}

class InAppBrowserFileSource extends InAppBrowserSource {
  InAppBrowserFileSource({required this.assetFilePath});

  String assetFilePath;
}

class InAppBrowserDataSource extends InAppBrowserSource {
  InAppBrowserDataSource({
    required this.data,
    required this.mimeType,
    required this.encoding,
    required this.baseUrl,
  });

  String data;
  String mimeType;
  String encoding;
  String baseUrl;
}

class InAppBrowserOpenRequest {
  InAppBrowserOpenRequest({
    required this.id,
    required this.source,
    required this.settings,
    required this.contextMenu,
    required this.initialUserScripts,
    required this.pullToRefreshSettings,
    required this.menuItems,
    this.windowId,
  });

  String id;
  int? windowId;
  InAppBrowserSource source;
  Map<String, Object?> settings;
  Map<String, Object?> contextMenu;
  List<Map<String, Object?>> initialUserScripts;
  Map<String, Object?> pullToRefreshSettings;
  List<Map<String, Object?>> menuItems;
}

@HostApi()
abstract class InAppBrowserManagerHostApi {
  void open(InAppBrowserOpenRequest request);

  void openWithSystemBrowser(String url);
}

@HostApi()
abstract class InAppBrowserHostApi {
  @asyncCallback
  void close();

  @asyncCallback
  void show();

  @asyncCallback
  void hide();

  bool isHidden();
}

@FlutterApi()
abstract class InAppBrowserFlutterApi {
  @asyncCallback
  void onBrowserCreated();

  @asyncCallback
  void onMenuItemClicked(int id);

  @asyncCallback
  void onExit();
}

class HeadlessWebViewSize {
  HeadlessWebViewSize({required this.width, required this.height});

  double width;
  double height;
}

@HostApi()
abstract class HeadlessWebViewManagerHostApi {
  void run(String id, HeadlessWebViewSize initialSize, Map<String, Object?> params);
}

@HostApi()
abstract class HeadlessWebViewHostApi {
  void dispose();

  void setSize(HeadlessWebViewSize size);

  HeadlessWebViewSize? getSize();
}

@FlutterApi()
abstract class HeadlessWebViewFlutterApi {
  @asyncCallback
  void onWebViewCreated();
}

class SafariBrowserMenuItem {
  SafariBrowserMenuItem({required this.id, required this.label, this.image});

  int id;
  String label;
  Map<String, Object?>? image;
}

class SafariBrowserOpenRequest {
  SafariBrowserOpenRequest({
    required this.id,
    required this.url,
    required this.settings,
    required this.menuItems,
  });

  String id;
  String url;
  Map<String, Object?> settings;
  List<SafariBrowserMenuItem> menuItems;
}

@HostApi()
abstract class SafariBrowserManagerHostApi {
  @asyncCallback
  void open(SafariBrowserOpenRequest request);

  bool isAvailable();

  @asyncCallback
  void clearWebsiteData();

  String prewarmConnections(List<String> urls);

  void invalidatePrewarmingToken(String tokenId);
}

@HostApi()
abstract class SafariBrowserHostApi {
  @asyncCallback
  void close();
}

@FlutterApi()
abstract class SafariBrowserFlutterApi {
  @asyncCallback
  void onOpened();

  @asyncCallback
  void onCompletedInitialLoad(bool didLoadSuccessfully);

  @asyncCallback
  void onInitialLoadDidRedirect(String url);

  @asyncCallback
  void onWillOpenInBrowser();

  @asyncCallback
  void onClosed();

  @asyncCallback
  void onItemActionPerform(int id, String url, String? title);
}

class WebAuthenticationSessionRequest {
  WebAuthenticationSessionRequest({
    required this.id,
    required this.url,
    required this.prefersEphemeralWebBrowserSession,
    this.callbackUrlScheme,
  });

  String id;
  String url;
  bool prefersEphemeralWebBrowserSession;
  String? callbackUrlScheme;
}

@HostApi()
abstract class WebAuthenticationSessionManagerHostApi {
  void create(WebAuthenticationSessionRequest request);

  bool isAvailable();
}

@HostApi()
abstract class WebAuthenticationSessionHostApi {
  bool canStart();

  bool start();

  void cancel();

  void dispose();
}

@FlutterApi()
abstract class WebAuthenticationSessionFlutterApi {
  @asyncCallback
  void onComplete(String? callbackUrl, int? errorCode);
}

class FindInteractionSession {
  FindInteractionSession({
    required this.resultCount,
    required this.highlightedResultIndex,
    required this.searchResultDisplayStyle,
  });

  int resultCount;
  int highlightedResultIndex;
  int searchResultDisplayStyle;
}

@HostApi()
abstract class FindInteractionHostApi {
  @asyncCallback
  void findAll(String? find);

  @asyncCallback
  void findNext(bool forward);

  @asyncCallback
  void clearMatches();

  void setSearchText(String? searchText);

  String? getSearchText();

  bool isFindNavigatorVisible();

  void updateResultCount();

  void presentFindNavigator();

  void dismissFindNavigator();

  FindInteractionSession? getActiveFindSession();
}

@FlutterApi()
abstract class FindInteractionFlutterApi {
  @asyncCallback
  void onFindResultReceived(int activeMatchOrdinal, int numberOfMatches, bool isDoneCounting);
}

@HostApi()
abstract class PullToRefreshHostApi {
  void setEnabled(bool enabled);

  bool isEnabled();

  void setRefreshing(bool refreshing);

  bool isRefreshing();

  void setColor(String color);

  void setBackgroundColor(String color);

  void setStyledTitle(Map<String, Object?> attributedTitle);
}

@FlutterApi()
abstract class PullToRefreshFlutterApi {
  @asyncCallback
  void onRefresh();
}

@HostApi()
abstract class PrintJobHostApi {
  void dismiss(bool animated);

  Map<String, Object?>? getInfo();

  void dispose();
}

@FlutterApi()
abstract class PrintJobFlutterApi {
  @asyncCallback
  void onComplete(bool completed, String? error);
}

class WebStorageDataRecord {
  WebStorageDataRecord({required this.displayName, required this.dataTypes});

  String displayName;
  List<String> dataTypes;
}

@HostApi()
abstract class WebStorageManagerHostApi {
  @asyncCallback
  List<WebStorageDataRecord> fetchDataRecords(List<String> dataTypes);

  @asyncCallback
  void removeDataFor(List<String> dataTypes, List<String> displayNames);

  @asyncCallback
  void removeDataModifiedSince(List<String> dataTypes, int timestampMilliseconds);
}

class CookieWriteRequest {
  CookieWriteRequest({
    required this.url,
    required this.name,
    required this.value,
    required this.path,
    this.domain,
    this.expiresDateMilliseconds,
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
  int? expiresDateMilliseconds;
  int? maxAge;
  bool? isSecure;
  bool? isHttpOnly;
  String? sameSite;
}

class WebViewCookie {
  WebViewCookie({
    required this.name,
    required this.value,
    required this.domain,
    required this.path,
    required this.isSessionOnly,
    required this.isSecure,
    required this.isHttpOnly,
    this.expiresDateMilliseconds,
    this.sameSite,
  });

  String name;
  String value;
  String domain;
  String path;
  bool isSessionOnly;
  bool isSecure;
  bool isHttpOnly;
  int? expiresDateMilliseconds;
  String? sameSite;
}

@HostApi()
abstract class CookieManagerHostApi {
  @asyncCallback
  bool setCookie(CookieWriteRequest request);

  @asyncCallback
  List<WebViewCookie> getCookies(String url);

  @asyncCallback
  List<WebViewCookie> getAllCookies();

  @asyncCallback
  bool deleteCookie(String url, String name, String path, String? domain);

  @asyncCallback
  bool deleteCookies(String url, String path, String? domain);

  @asyncCallback
  bool deleteAllCookies();
}

class HttpAuthProtectionSpaceKey {
  HttpAuthProtectionSpaceKey({required this.host, required this.port, this.protocolName, this.realm});

  String host;
  int port;
  String? protocolName;
  String? realm;
}

class HttpAuthCredentialGroup {
  HttpAuthCredentialGroup({required this.protectionSpace, required this.credentials});

  WebViewProtectionSpace protectionSpace;
  List<WebViewAuthCredential> credentials;
}

@HostApi()
abstract class HttpAuthCredentialDatabaseHostApi {
  List<HttpAuthCredentialGroup> getAllAuthCredentials();

  List<WebViewAuthCredential> getHttpAuthCredentials(HttpAuthProtectionSpaceKey space);

  void setHttpAuthCredential(HttpAuthProtectionSpaceKey space, String username, String password);

  void removeHttpAuthCredential(HttpAuthProtectionSpaceKey space, String username, String password);

  void removeHttpAuthCredentials(HttpAuthProtectionSpaceKey space);

  void clearAllAuthCredentials();
}

class ProxyOverrideRelayHop {
  ProxyOverrideRelayHop({this.http3RelayEndpoint, this.http2RelayEndpoint, this.additionalHTTPHeaders});

  String? http3RelayEndpoint;
  String? http2RelayEndpoint;
  Map<String, String>? additionalHTTPHeaders;
}

class ProxyOverrideRule {
  ProxyOverrideRule({
    required this.url,
    this.allowFailover,
    this.excludedDomains,
    this.matchDomains,
    this.username,
    this.password,
    this.relayHop1,
    this.relayHop2,
  });

  String url;
  bool? allowFailover;
  List<String>? excludedDomains;
  List<String>? matchDomains;
  String? username;
  String? password;
  ProxyOverrideRelayHop? relayHop1;
  ProxyOverrideRelayHop? relayHop2;
}

@HostApi()
abstract class ProxyControllerHostApi {
  void setProxyOverride(List<ProxyOverrideRule> rules);

  void clearProxyOverride();
}
