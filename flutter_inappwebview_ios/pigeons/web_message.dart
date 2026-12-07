// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'package:pigeon/pigeon.dart';

@HostApi()
abstract class CookieManagerHostApi {
  @asyncCallback
  bool deleteAllCookies();

  @asyncCallback
  bool deleteCookie(String url, String name, String path, String? domain);

  @asyncCallback
  bool deleteCookies(String url, String path, String? domain);

  @asyncCallback
  List<WebViewCookie> getAllCookies();

  @asyncCallback
  List<WebViewCookie> getCookies(String url);

  @asyncCallback
  bool setCookie(CookieWriteRequest request);
}

class CookieWriteRequest {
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
}

class CSSLinkAttributes {
  String? id;

  String? media;
  String? crossOrigin;
  String? integrity;
  String? referrerPolicy;
  bool? disabled;
  bool? alternate;
  String? title;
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
}

@FlutterApi()
abstract class FindInteractionFlutterApi {
  @asyncCallback
  void onFindResultReceived(int activeMatchOrdinal, int numberOfMatches, bool isDoneCounting);
}

@HostApi()
abstract class FindInteractionHostApi {
  @asyncCallback
  void clearMatches();

  void dismissFindNavigator();

  @asyncCallback
  void findAll(String? find);

  @asyncCallback
  void findNext(bool forward);

  FindInteractionSession? getActiveFindSession();

  String? getSearchText();

  bool isFindNavigatorVisible();

  void presentFindNavigator();

  void setSearchText(String? searchText);

  void updateResultCount();
}

class FindInteractionSession {
  int resultCount;

  int highlightedResultIndex;
  int searchResultDisplayStyle;
  FindInteractionSession({
    required this.resultCount,
    required this.highlightedResultIndex,
    required this.searchResultDisplayStyle,
  });
}

@FlutterApi()
abstract class HeadlessWebViewFlutterApi {
  @asyncCallback
  void onWebViewCreated();
}

@HostApi()
abstract class HeadlessWebViewHostApi {
  void dispose();

  HeadlessWebViewSize? getSize();

  void setSize(HeadlessWebViewSize size);
}

@HostApi()
abstract class HeadlessWebViewManagerHostApi {
  void run(String id, HeadlessWebViewSize initialSize, Map<String, Object?> params);
}

class HeadlessWebViewSize {
  double width;

  double height;
  HeadlessWebViewSize({required this.width, required this.height});
}

@HostApi()
abstract class HttpAuthCredentialDatabaseHostApi {
  void clearAllAuthCredentials();

  List<HttpAuthCredentialGroup> getAllAuthCredentials();

  List<WebViewAuthCredential> getHttpAuthCredentials(HttpAuthProtectionSpaceKey space);

  void removeHttpAuthCredential(HttpAuthProtectionSpaceKey space, String username, String password);

  void removeHttpAuthCredentials(HttpAuthProtectionSpaceKey space);

  void setHttpAuthCredential(HttpAuthProtectionSpaceKey space, String username, String password);
}

class HttpAuthCredentialGroup {
  WebViewProtectionSpace protectionSpace;

  List<WebViewAuthCredential> credentials;
  HttpAuthCredentialGroup({required this.protectionSpace, required this.credentials});
}

class HttpAuthProtectionSpaceKey {
  String host;

  int port;
  String? protocolName;
  String? realm;
  HttpAuthProtectionSpaceKey({required this.host, required this.port, this.protocolName, this.realm});
}

class InAppBrowserDataSource extends InAppBrowserSource {
  String data;

  String mimeType;
  String encoding;
  String baseUrl;
  InAppBrowserDataSource({
    required this.data,
    required this.mimeType,
    required this.encoding,
    required this.baseUrl,
  });
}

class InAppBrowserFileSource extends InAppBrowserSource {
  String assetFilePath;

  InAppBrowserFileSource({required this.assetFilePath});
}

@FlutterApi()
abstract class InAppBrowserFlutterApi {
  @asyncCallback
  void onBrowserCreated();

  @asyncCallback
  void onExit();

  @asyncCallback
  void onMenuItemClicked(int id);
}

@HostApi()
abstract class InAppBrowserHostApi {
  @asyncCallback
  void close();

  @asyncCallback
  void hide();

  bool isHidden();

  @asyncCallback
  void show();
}

@HostApi()
abstract class InAppBrowserManagerHostApi {
  void open(InAppBrowserOpenRequest request);

  void openWithSystemBrowser(String url);
}

class InAppBrowserOpenRequest {
  String id;

  int? windowId;
  InAppBrowserSource source;
  Map<String, Object?> settings;
  Map<String, Object?> contextMenu;
  List<Map<String, Object?>> initialUserScripts;
  Map<String, Object?> pullToRefreshSettings;
  List<Map<String, Object?>> menuItems;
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
}

sealed class InAppBrowserSource {}

class InAppBrowserUrlSource extends InAppBrowserSource {
  WebViewNavigationRequest request;

  InAppBrowserUrlSource({required this.request});
}

@HostApi()
abstract class JavaScriptBridgeConfigurationHostApi {
  String getJavaScriptBridgeName();

  void setJavaScriptBridgeName(String bridgeName);
}

@FlutterApi()
abstract class JavaScriptBridgeFlutterApi {
  @asyncCallback
  JavaScriptHandlerReply callHandler(JavaScriptHandlerRequest request);
}

@HostApi()
abstract class JavaScriptExecutionHostApi {
  void addUserScript(JavaScriptUserScript script);

  @asyncCallback
  JavaScriptExecutionResult? callAsyncJavaScript(
    String functionBody,
    Map<String, Object?> arguments,
    String? contentWorldName,
  );

  @asyncCallback
  JavaScriptExecutionResult? evaluateJavascript(String source, String? contentWorldName);

  @asyncCallback
  void injectJavascriptFileFromUrl(String url, JavaScriptFileAttributes? attributes, String? callbackId);

  void removeAllUserScripts();

  void removeUserScript(JavaScriptUserScriptTime injectionTime, int index);

  void removeUserScriptsByGroupName(String groupName);
}

class JavaScriptExecutionResult {
  Object? value;

  String? error;
  JavaScriptExecutionResult({this.value, this.error});
}

class JavaScriptFileAttributes {
  String? type;

  String? id;
  bool? isAsync;
  bool? deferScript;
  String? crossOrigin;
  String? integrity;
  bool? noModule;
  String? nonce;
  String? referrerPolicy;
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
}

class JavaScriptHandlerFailure extends JavaScriptHandlerReply {
  String message;

  JavaScriptHandlerFailure({required this.message});
}

sealed class JavaScriptHandlerReply {}

class JavaScriptHandlerRequest {
  String handlerName;

  String argumentsJson;
  bool isMainFrame;
  String? origin;
  String? requestUrl;
  JavaScriptHandlerRequest({
    required this.handlerName,
    required this.argumentsJson,
    required this.isMainFrame,
    this.origin,
    this.requestUrl,
  });
}

class JavaScriptHandlerResult extends JavaScriptHandlerReply {
  String json;

  JavaScriptHandlerResult({required this.json});
}

class JavaScriptUserScript {
  String source;

  JavaScriptUserScriptTime injectionTime;
  bool forMainFrameOnly;
  String contentWorldName;
  List<String> allowedOriginRules;
  String? groupName;
  JavaScriptUserScript({
    required this.source,
    required this.injectionTime,
    required this.forMainFrameOnly,
    required this.contentWorldName,
    required this.allowedOriginRules,
    this.groupName,
  });
}

enum JavaScriptUserScriptTime { documentStart, documentEnd }

@FlutterApi()
abstract class PrintJobFlutterApi {
  @asyncCallback
  void onComplete(bool completed, String? error);
}

@HostApi()
abstract class PrintJobHostApi {
  void dismiss(bool animated);

  void dispose();

  Map<String, Object?>? getInfo();
}

@HostApi()
abstract class ProxyControllerHostApi {
  void clearProxyOverride();

  void setProxyOverride(List<ProxyOverrideRule> rules);
}

class ProxyOverrideRelayHop {
  String? http3RelayEndpoint;

  String? http2RelayEndpoint;
  Map<String, String>? additionalHTTPHeaders;
  ProxyOverrideRelayHop({this.http3RelayEndpoint, this.http2RelayEndpoint, this.additionalHTTPHeaders});
}

class ProxyOverrideRule {
  String url;

  bool? allowFailover;
  List<String>? excludedDomains;
  List<String>? matchDomains;
  String? username;
  String? password;
  ProxyOverrideRelayHop? relayHop1;
  ProxyOverrideRelayHop? relayHop2;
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
}

@FlutterApi()
abstract class PullToRefreshFlutterApi {
  @asyncCallback
  void onRefresh();
}

@HostApi()
abstract class PullToRefreshHostApi {
  bool isEnabled();

  bool isRefreshing();

  void setBackgroundColor(String color);

  void setColor(String color);

  void setEnabled(bool enabled);

  void setRefreshing(bool refreshing);

  void setStyledTitle(Map<String, Object?> attributedTitle);
}

@FlutterApi()
abstract class SafariBrowserFlutterApi {
  @asyncCallback
  void onClosed();

  @asyncCallback
  void onCompletedInitialLoad(bool didLoadSuccessfully);

  @asyncCallback
  void onInitialLoadDidRedirect(String url);

  @asyncCallback
  void onItemActionPerform(int id, String url, String? title);

  @asyncCallback
  void onOpened();

  @asyncCallback
  void onWillOpenInBrowser();
}

@HostApi()
abstract class SafariBrowserHostApi {
  @asyncCallback
  void close();
}

@HostApi()
abstract class SafariBrowserManagerHostApi {
  @asyncCallback
  void clearWebsiteData();

  void invalidatePrewarmingToken(String tokenId);

  bool isAvailable();

  @asyncCallback
  void open(SafariBrowserOpenRequest request);

  String prewarmConnections(List<String> urls);
}

class SafariBrowserMenuItem {
  int id;

  String label;
  Map<String, Object?>? image;
  SafariBrowserMenuItem({required this.id, required this.label, this.image});
}

class SafariBrowserOpenRequest {
  String id;

  String url;
  Map<String, Object?> settings;
  List<SafariBrowserMenuItem> menuItems;
  SafariBrowserOpenRequest({
    required this.id,
    required this.url,
    required this.settings,
    required this.menuItems,
  });
}

@FlutterApi()
abstract class WebAuthenticationSessionFlutterApi {
  @asyncCallback
  void onComplete(String? callbackUrl, int? errorCode);
}

@HostApi()
abstract class WebAuthenticationSessionHostApi {
  void cancel();

  bool canStart();

  void dispose();

  bool start();
}

@HostApi()
abstract class WebAuthenticationSessionManagerHostApi {
  void create(WebAuthenticationSessionRequest request);

  bool isAvailable();
}

class WebAuthenticationSessionRequest {
  String id;

  String url;
  bool prefersEphemeralWebBrowserSession;
  String? callbackUrlScheme;
  WebAuthenticationSessionRequest({
    required this.id,
    required this.url,
    required this.prefersEphemeralWebBrowserSession,
    this.callbackUrlScheme,
  });
}

class WebMessageBytes extends WebMessagePayload {
  Uint8List value;

  WebMessageBytes({required this.value});
}

class WebMessageData {
  WebMessagePayload payload;

  List<WebMessagePortReference> ports;
  WebMessageData({required this.payload, required this.ports});
}

@FlutterApi()
abstract class WebMessageFlutterApi {
  @asyncCallback
  void onMessage(int index, WebMessagePayload payload);
}

@HostApi()
abstract class WebMessageHostApi {
  void addWebMessageListener(WebMessageListenerRegistration registration);

  @asyncCallback
  String? createWebMessageChannel();

  @asyncCallback
  void postWebMessage(WebMessageData message, String? targetOrigin);
}

@FlutterApi()
abstract class WebMessageListenerFlutterApi {
  @asyncCallback
  void onPostMessage(WebMessagePayload payload, String? sourceOrigin, bool isMainFrame, String replyTarget);
}

@HostApi()
abstract class WebMessageListenerHostApi {
  @asyncCallback
  void postReply(String? replyTarget, WebMessagePayload payload);
}

class WebMessageListenerRegistration {
  String id;

  String jsObjectName;
  List<String> allowedOriginRules;
  WebMessageListenerRegistration({
    required this.id,
    required this.jsObjectName,
    required this.allowedOriginRules,
  });
}

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_ios',
    dartOut: 'lib/src/web_message/web_message_api.g.dart',
    swiftOut: 'ios/flutter_inappwebview_ios/Sources/flutter_inappwebview_ios/InAppWebView/WebMessage/WebMessageApi.g.swift',
    swiftOptions: SwiftOptions(),
  ),
)
sealed class WebMessagePayload {}

@HostApi()
abstract class WebMessagePortHostApi {
  @asyncCallback
  void close(int index);

  @asyncCallback
  void postMessage(int index, WebMessageData message);

  @asyncCallback
  void setWebMessageCallback(int index);
}

class WebMessagePortReference {
  String channelId;

  int index;
  WebMessagePortReference({required this.channelId, required this.index});
}

class WebMessageText extends WebMessagePayload {
  String? value;

  WebMessageText({this.value});
}

class WebStorageDataRecord {
  String displayName;

  List<String> dataTypes;
  WebStorageDataRecord({required this.displayName, required this.dataTypes});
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

class WebViewAuthCredential {
  List<Uint8List> certificates;

  int persistence;
  String? username;
  String? password;
  WebViewAuthCredential({
    required this.certificates,
    required this.persistence,
    this.username,
    this.password,
  });
}

class WebViewAuthenticationChallenge {
  WebViewProtectionSpace protectionSpace;

  int previousFailureCount;
  WebViewAuthFailureResponse? failureResponse;
  String? error;
  WebViewAuthCredential? proposedCredential;
  WebViewAuthenticationChallenge({
    required this.protectionSpace,
    required this.previousFailureCount,
    this.failureResponse,
    this.error,
    this.proposedCredential,
  });
}

class WebViewAuthFailureResponse {
  int expectedContentLength;

  String? mimeType;
  String? suggestedFilename;
  String? textEncodingName;
  String? url;
  Map<String, String>? headers;
  int? statusCode;
  WebViewAuthFailureResponse({
    required this.expectedContentLength,
    this.mimeType,
    this.suggestedFilename,
    this.textEncodingName,
    this.url,
    this.headers,
    this.statusCode,
  });
}

class WebViewClientCertResponse {
  String certificatePath;

  String? certificatePassword;
  String? keyStoreType;
  int? action;
  WebViewClientCertResponse({
    required this.certificatePath,
    this.certificatePassword,
    this.keyStoreType,
    this.action,
  });
}

@HostApi()
abstract class WebViewConfigurationHostApi {
  Map<String, Object?>? getSettings();

  void injectCSSCode(String source);

  void injectCSSFileFromUrl(String urlFile, CSSLinkAttributes? attributes);

  void setSettings(Map<String, Object?> settings);
}

class WebViewContextMenuIntegerId extends WebViewContextMenuItemId {
  int value;

  WebViewContextMenuIntegerId({required this.value});
}

sealed class WebViewContextMenuItemId {}

class WebViewContextMenuStringId extends WebViewContextMenuItemId {
  String value;

  WebViewContextMenuStringId({required this.value});
}

class WebViewCookie {
  String name;

  String value;
  String domain;
  String path;
  bool isSessionOnly;
  bool isSecure;
  bool isHttpOnly;
  int? expiresDateMilliseconds;
  String? sameSite;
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
}

class WebViewCustomSchemeResponse {
  Uint8List data;

  String contentType;
  String contentEncoding;
  WebViewCustomSchemeResponse({required this.data, required this.contentType, required this.contentEncoding});
}

class WebViewDownloadRequest {
  String url;

  int contentLength;
  String? userAgent;
  String? contentDisposition;
  String? mimeType;
  String? suggestedFilename;
  String? textEncodingName;
  WebViewDownloadRequest({
    required this.url,
    required this.contentLength,
    this.userAgent,
    this.contentDisposition,
    this.mimeType,
    this.suggestedFilename,
    this.textEncodingName,
  });
}

class WebViewFocusNode {
  String? url;

  String? title;
  String? src;
  WebViewFocusNode({this.url, this.title, this.src});
}

class WebViewHistoryItemData {
  String url;

  String originalUrl;
  String? title;
  int index;
  int offset;
  WebViewHistoryItemData({
    required this.url,
    required this.originalUrl,
    required this.index,
    required this.offset,
    this.title,
  });
}

class WebViewHistorySnapshot {
  int currentIndex;

  List<WebViewHistoryItemData> items;
  WebViewHistorySnapshot({required this.currentIndex, required this.items});
}

class WebViewHitTestResult {
  int type;

  String? extra;
  WebViewHitTestResult({required this.type, this.extra});
}

class WebViewHttpAuthResponse {
  String username;

  String password;
  bool permanentPersistence;
  int? action;
  WebViewHttpAuthResponse({
    required this.username,
    required this.password,
    required this.permanentPersistence,
    this.action,
  });
}

class WebViewImageReference {
  String? url;

  WebViewImageReference({this.url});
}

class WebViewJavaScriptDialogRequest {
  String? url;

  String message;
  bool isMainFrame;
  String? defaultValue;
  WebViewJavaScriptDialogRequest({
    required this.message,
    required this.isMainFrame,
    this.url,
    this.defaultValue,
  });
}

class WebViewJavaScriptDialogResponse {
  String message;

  String confirmButtonTitle;
  bool handledByClient;
  String? cancelButtonTitle;
  String? defaultValue;
  String? value;
  int? action;
  WebViewJavaScriptDialogResponse({
    required this.message,
    required this.confirmButtonTitle,
    required this.handledByClient,
    this.cancelButtonTitle,
    this.defaultValue,
    this.value,
    this.action,
  });
}

enum WebViewLoadEvent { started, stopped }

@HostApi()
abstract class WebViewManagerHostApi {
  @asyncCallback
  void clearAllCache(bool includeDiskFiles);

  void disposeKeepAlive(String keepAliveId);

  @asyncCallback
  String? getDefaultUserAgent();

  bool handlesURLScheme(String urlScheme);
}

class WebViewNavigationAction {
  WebViewNavigationRequest request;

  bool isForMainFrame;
  int navigationType;
  WebViewNavigationFrame sourceFrame;
  WebViewNavigationFrame? targetFrame;
  bool shouldPerformDownload;
  WebViewNavigationAction({
    required this.request,
    required this.isForMainFrame,
    required this.navigationType,
    required this.sourceFrame,
    required this.shouldPerformDownload,
    this.targetFrame,
  });
}

@FlutterApi()
abstract class WebViewNavigationFlutterApi {
  @asyncCallback
  void onDidReceiveServerRedirectForProvisionalNavigation();

  @asyncCallback
  void onLoadEvent(WebViewLoadEvent event, String? url);

  @asyncCallback
  WebViewNavigationPolicy? onNavigationResponse(WebViewNavigationResponse response);

  @asyncCallback
  void onPageCommitVisible(String? url);

  @asyncCallback
  void onReceivedError(WebViewResourceRequest request, WebViewResourceError error);

  @asyncCallback
  void onReceivedHttpError(WebViewResourceRequest request, WebViewResourceResponse errorResponse);

  @asyncCallback
  void onUpdateVisitedHistory(String? url, bool? isReload);

  @asyncCallback
  void onWebContentProcessDidTerminate();

  @asyncCallback
  WebViewNavigationPolicy? shouldOverrideUrlLoading(WebViewNavigationAction action);
}

class WebViewNavigationFrame {
  bool isMainFrame;

  WebViewNavigationRequest? request;
  WebViewSecurityOrigin securityOrigin;
  WebViewNavigationFrame({required this.isMainFrame, required this.securityOrigin, this.request});
}

@HostApi()
abstract class WebViewNavigationHostApi {
  bool canGoBack();

  bool canGoBackOrForward(int steps);

  bool canGoForward();

  WebViewHistorySnapshot? getCopyBackForwardList();

  String? getOriginalUrl();

  int? getProgress();

  String? getTitle();

  String? getUrl();

  void goBack();

  void goBackOrForward(int steps);

  void goForward();

  bool isLoading();

  void loadData(String data, String mimeType, String encoding, String baseUrl, String? allowingReadAccessTo);

  void loadFile(String assetFilePath);

  void loadSimulatedRequest(
    WebViewNavigationRequest request,
    Uint8List data,
    WebViewSimulatedResponse? response,
  );

  void loadUrl(WebViewNavigationRequest request, String? allowingReadAccessTo);

  void postUrl(String url, Uint8List postData);

  void reload();

  void reloadFromOrigin();

  bool restoreState(Uint8List? state);

  Uint8List? saveState();

  void stopLoading();
}

enum WebViewNavigationPolicy { cancel, allow, download }

class WebViewNavigationRequest {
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
}

class WebViewNavigationResponse {
  String? url;

  String? mimeType;
  String? suggestedFilename;
  String? textEncodingName;
  int expectedContentLength;
  Map<String, String>? headers;
  int? statusCode;
  bool isForMainFrame;
  bool canShowMimeType;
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
}

class WebViewNewWindowRequest {
  WebViewNavigationAction action;

  int windowId;
  WebViewWindowFeatures features;
  bool? isDialog;
  WebViewNewWindowRequest({
    required this.action,
    required this.windowId,
    required this.features,
    this.isDialog,
  });
}

@HostApi()
abstract class WebViewOperationsHostApi {
  void clearFocus();

  @asyncCallback
  void closeAllMediaPresentations();

  @asyncCallback
  Uint8List? createPdf(Map<String, Object?>? configuration);

  @asyncCallback
  Uint8List? createWebArchiveData();

  int? getCameraCaptureState();

  Uint8List? getCertificate();

  @asyncCallback
  WebViewHitTestResult? getHitTestResult();

  String? getMetaThemeColor();

  int? getMicrophoneCaptureState();

  @asyncCallback
  String? getSelectedText();

  bool hasOnlySecureContent();

  void hideInputMethod();

  bool isInFullscreen();

  @asyncCallback
  bool isSecureContext();

  @asyncCallback
  void pauseAllMediaPlayback();

  void pauseTimers();

  String? printCurrentPage(Map<String, Object?>? settings);

  bool? requestFocus();

  @asyncCallback
  WebViewFocusNode? requestFocusNodeHref();

  @asyncCallback
  WebViewImageReference? requestImageRef();

  @asyncCallback
  int? requestMediaPlaybackState();

  void resumeTimers();

  @asyncCallback
  String? saveWebArchive(String filePath, bool autoname);

  @asyncCallback
  void setAllMediaPlaybackSuspended(bool suspended);

  @asyncCallback
  void setCameraCaptureState(int state);

  void setContextMenu(Map<String, Object?>? contextMenu);

  void setInputMethodEnabled(bool enabled);

  @asyncCallback
  void setMicrophoneCaptureState(int state);

  @asyncCallback
  Uint8List? takeScreenshot(Map<String, Object?>? configuration);
}

class WebViewPermissionRequest {
  String origin;

  List<WebViewPermissionResource> resources;
  WebViewNavigationFrame frame;
  WebViewPermissionRequest({required this.origin, required this.resources, required this.frame});
}

enum WebViewPermissionResource { camera, microphone, cameraAndMicrophone, deviceOrientationAndMotion }

class WebViewProtectionSpace {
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
}

class WebViewResourceError {
  int code;

  String errorDescription;
  WebViewResourceError({required this.code, required this.errorDescription});
}

class WebViewResourceRequest {
  String url;

  Map<String, String>? headers;
  bool isRedirect;
  bool hasGesture;
  bool? isForMainFrame;
  String method;
  WebViewResourceRequest({
    required this.url,
    required this.isRedirect,
    required this.hasGesture,
    required this.method,
    this.headers,
    this.isForMainFrame,
  });
}

class WebViewResourceResponse {
  String contentType;

  String contentEncoding;
  Uint8List? data;
  Map<String, String>? headers;
  int? statusCode;
  String? reasonPhrase;
  WebViewResourceResponse({
    required this.contentType,
    required this.contentEncoding,
    this.data,
    this.headers,
    this.statusCode,
    this.reasonPhrase,
  });
}

@FlutterApi()
abstract class WebViewSecurityFlutterApi {
  @asyncCallback
  void onCameraCaptureStateChanged(int? oldState, int? newState);

  @asyncCallback
  void onMicrophoneCaptureStateChanged(int? oldState, int? newState);

  @asyncCallback
  int? onPermissionRequest(WebViewPermissionRequest request);

  @asyncCallback
  WebViewClientCertResponse? onReceivedClientCertRequest(WebViewProtectionSpace protectionSpace);

  @asyncCallback
  WebViewHttpAuthResponse? onReceivedHttpAuthRequest(WebViewAuthenticationChallenge challenge);

  @asyncCallback
  int? onReceivedServerTrustAuthRequest(WebViewProtectionSpace protectionSpace);

  @asyncCallback
  bool? shouldAllowDeprecatedTLS(WebViewAuthenticationChallenge challenge);
}

class WebViewSecurityOrigin {
  String host;

  int port;
  String scheme;
  WebViewSecurityOrigin({required this.host, required this.port, required this.scheme});
}

class WebViewSimulatedResponse {
  String? url;

  String? mimeType;
  int? expectedContentLength;
  String? textEncodingName;
  WebViewSimulatedResponse({this.url, this.mimeType, this.expectedContentLength, this.textEncodingName});
}

@FlutterApi()
abstract class WebViewUiFlutterApi {
  @asyncCallback
  void onCloseWindow();

  @asyncCallback
  void onConsoleMessage(String message, int messageLevel);

  @asyncCallback
  void onContextMenuActionItemClicked(WebViewContextMenuItemId id, String title);

  @asyncCallback
  void onCreateContextMenu(WebViewHitTestResult hitTestResult);

  @asyncCallback
  bool? onCreateWindow(WebViewNewWindowRequest request);

  @asyncCallback
  void onDownloadStarting(WebViewDownloadRequest request);

  @asyncCallback
  void onEnterFullscreen();

  @asyncCallback
  void onExitFullscreen();

  @asyncCallback
  void onHideContextMenu();

  @asyncCallback
  WebViewJavaScriptDialogResponse? onJsAlert(WebViewJavaScriptDialogRequest request);

  @asyncCallback
  WebViewJavaScriptDialogResponse? onJsConfirm(WebViewJavaScriptDialogRequest request);

  @asyncCallback
  WebViewJavaScriptDialogResponse? onJsPrompt(WebViewJavaScriptDialogRequest request);

  @asyncCallback
  WebViewCustomSchemeResponse? onLoadResourceWithCustomScheme(WebViewResourceRequest request);

  @asyncCallback
  void onLongPressHitTestResult(WebViewHitTestResult hitTestResult);

  @asyncCallback
  bool? onPrintRequest(String? url, String? printJobId);

  @asyncCallback
  void onProgressChanged(int progress);

  @asyncCallback
  void onTitleChanged(String? title);
}

@FlutterApi()
abstract class WebViewViewportFlutterApi {
  @asyncCallback
  void onContentSizeChanged(double oldWidth, double oldHeight, double newWidth, double newHeight);

  @asyncCallback
  void onOverScrolled(int x, int y, bool clampedX, bool clampedY);

  @asyncCallback
  void onScrollChanged(int x, int y);

  @asyncCallback
  void onZoomScaleChanged(double oldScale, double newScale);
}

@HostApi()
abstract class WebViewViewportHostApi {
  bool canScrollHorizontally();

  bool canScrollVertically();

  int? getContentHeight();

  int? getContentWidth();

  int? getScrollX();

  int? getScrollY();

  double? getZoomScale();

  void scrollBy(int x, int y, bool animated);

  void scrollTo(int x, int y, bool animated);

  void zoomBy(double zoomFactor, bool animated);
}

class WebViewWindowFeatures {
  bool? allowsResizing;

  double? height;
  bool? menuBarVisibility;
  bool? statusBarVisibility;
  bool? toolbarsVisibility;
  double? width;
  double? x;
  double? y;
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
}
