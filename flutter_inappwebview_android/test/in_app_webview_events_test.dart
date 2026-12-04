import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_android/flutter_inappwebview_android.dart';
import 'package:flutter_inappwebview_android/src/pigeon/in_app_browser_api.g.dart'
    as browser_pigeon;
import 'package:flutter_inappwebview_android/src/pigeon/in_app_webview_api.g.dart'
    as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

// Events of one WebView (Java to Dart): the notifications (part A), the events
// that Dart answers (part B) and the request interception, context menu and
// file chooser events (part C). The typed channel is
// `InAppWebViewFlutterApi.<method>.<suffix>`, with the suffix of the old
// channel name without the `com.pichillilorenzo/` prefix.

const _eventPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.InAppWebViewFlutterApi';
const _browserManagerPrefix =
    'dev.flutter.pigeon.flutter_inappwebview_android.InAppBrowserManagerHostApi';

TestDefaultBinaryMessenger get _messenger =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

/// Sends `InAppWebViewFlutterApi.<method>.<suffix>` as Java would and returns
/// the decoded reply (`[]` for a void success, `[code, message, details]` for
/// an error), or null when nobody handles the channel.
Future<List<Object?>?> _send(
  String suffix,
  String method, [
  List<Object?> arguments = const <Object?>[],
]) async {
  const codec = pigeon.InAppWebViewFlutterApi.pigeonChannelCodec;
  final reply = await _messenger.handlePlatformMessage(
    '$_eventPrefix.$method.$suffix',
    codec.encodeMessage(arguments),
    (_) {},
  );
  return reply == null ? null : codec.decodeMessage(reply) as List<Object?>?;
}

final _request = pigeon.AndroidWebResourceRequest(
  url: 'https://a.test/x',
  method: 'GET',
  headers: <String?, String?>{'accept': '*/*'},
  hasGesture: false,
  isForMainFrame: true,
  isRedirect: false,
);

final _response = pigeon.AndroidWebResourceResponse(
  statusCode: 404,
  reasonPhrase: 'Not Found',
  headers: <String?, String?>{'content-type': 'text/html'},
);

final _download = pigeon.AndroidDownloadStartRequest(
  url: 'https://a.test/file.zip',
  userAgent: 'UA',
  contentDisposition: 'attachment',
  mimeType: 'application/zip',
  contentLength: 1234,
  suggestedFilename: 'file.zip',
);

final int _badUrl = WebResourceErrorType.BAD_URL.toNativeValue()!;
final int _warning = ConsoleMessageLevel.WARNING.toNativeValue()!;
final int _emailType = InAppWebViewHitTestResultType.EMAIL_TYPE
    .toNativeValue()!;
final int _important = RendererPriority.RENDERER_PRIORITY_IMPORTANT
    .toNativeValue()!;

/// One notification: what Java sends and the line each callback records.
typedef _Event = ({String method, List<Object?> arguments, String expected});

List<_Event> _events() => <_Event>[
  (
    method: 'onLoadStart',
    arguments: ['https://a.test/'],
    expected: 'onLoadStart https://a.test/',
  ),
  (method: 'onLoadStart', arguments: [null], expected: 'onLoadStart null'),
  (
    method: 'onLoadStop',
    arguments: ['https://a.test/done'],
    expected: 'onLoadStop https://a.test/done',
  ),
  (
    method: 'onProgressChanged',
    arguments: [42],
    expected: 'onProgressChanged 42',
  ),
  (
    method: 'onTitleChanged',
    arguments: ['Title'],
    expected: 'onTitleChanged Title',
  ),
  (
    method: 'onTitleChanged',
    arguments: [null],
    expected: 'onTitleChanged null',
  ),
  (
    method: 'onUpdateVisitedHistory',
    arguments: ['https://a.test/h', true],
    expected: 'onUpdateVisitedHistory https://a.test/h true',
  ),
  (
    method: 'onPageCommitVisible',
    arguments: ['https://a.test/c'],
    expected: 'onPageCommitVisible https://a.test/c',
  ),
  (
    method: 'onReceivedError',
    arguments: [
      _request,
      pigeon.AndroidWebResourceError(type: _badUrl, description: 'bad url'),
    ],
    expected: 'onReceivedError https://a.test/x GET $_badUrl bad url',
  ),
  (
    method: 'onReceivedHttpError',
    arguments: [_request, _response],
    expected: 'onReceivedHttpError https://a.test/x 404 Not Found',
  ),
  (
    method: 'onConsoleMessage',
    arguments: ['hello', _warning],
    expected: 'onConsoleMessage hello $_warning',
  ),
  (
    method: 'onScrollChanged',
    arguments: [3, 4],
    expected: 'onScrollChanged 3 4',
  ),
  (
    method: 'onOverScrolled',
    arguments: [1, 2, true, false],
    expected: 'onOverScrolled 1 2 true false',
  ),
  (
    method: 'onZoomScaleChanged',
    arguments: [1.0, 2.5],
    expected: 'onZoomScaleChanged 1.0 2.5',
  ),
  (
    method: 'onReceivedIcon',
    arguments: [
      Uint8List.fromList([1, 2, 3]),
    ],
    expected: 'onReceivedIcon [1, 2, 3]',
  ),
  (
    method: 'onReceivedTouchIconUrl',
    arguments: ['https://a.test/icon.png', true],
    expected: 'onReceivedTouchIconUrl https://a.test/icon.png true',
  ),
  (
    method: 'onLongPressHitTestResult',
    arguments: [
      pigeon.AndroidHitTestResult(type: _emailType, extra: 'mailto:x@a.test'),
    ],
    expected: 'onLongPressHitTestResult $_emailType mailto:x@a.test',
  ),
  (
    method: 'onEnterFullscreen',
    arguments: <Object?>[],
    expected: 'onEnterFullscreen',
  ),
  (
    method: 'onExitFullscreen',
    arguments: <Object?>[],
    expected: 'onExitFullscreen',
  ),
  (
    method: 'onRequestFocus',
    arguments: <Object?>[],
    expected: 'onRequestFocus',
  ),
  (method: 'onCloseWindow', arguments: <Object?>[], expected: 'onCloseWindow'),
  (
    method: 'onGeolocationPermissionsHidePrompt',
    arguments: <Object?>[],
    expected: 'onGeolocationPermissionsHidePrompt',
  ),
  (
    method: 'onPermissionRequestCanceled',
    arguments: [
      'https://a.test',
      <String?>[
        'android.webkit.resource.AUDIO_CAPTURE',
        'android.webkit.resource.VIDEO_CAPTURE',
      ],
    ],
    expected:
        'onPermissionRequestCanceled https://a.test '
        '[android.webkit.resource.AUDIO_CAPTURE, '
        'android.webkit.resource.VIDEO_CAPTURE]',
  ),
  (
    method: 'onReceivedLoginRequest',
    arguments: ['realm', 'account', 'args'],
    expected: 'onReceivedLoginRequest realm account args',
  ),
  (
    method: 'onRenderProcessGone',
    arguments: [true, _important],
    expected: 'onRenderProcessGone true $_important',
  ),
  (
    method: 'onDownloadStarting',
    arguments: [_download],
    expected: 'onDownloadStarting https://a.test/file.zip file.zip application/zip 1234',
  ),
];

/// Formats what a callback received, the same for the WebView params and the
/// InAppBrowser events.
String _error(WebResourceRequest request, WebResourceError error) =>
    'onReceivedError ${request.url} ${request.method} '
    '${error.type.toNativeValue()} ${error.description}';

String _httpError(WebResourceRequest request, WebResourceResponse response) =>
    'onReceivedHttpError ${request.url} ${response.statusCode} '
    '${response.reasonPhrase}';

String _console(ConsoleMessage message) =>
    'onConsoleMessage ${message.message} '
    '${message.messageLevel.toNativeValue()}';

String _hitTest(InAppWebViewHitTestResult result) =>
    'onLongPressHitTestResult ${result.type?.toNativeValue()} ${result.extra}';

String _permission(PermissionRequest request) =>
    'onPermissionRequestCanceled ${request.origin} '
    '${request.resources.map((e) => e.toNativeValue()).toList()}';

String _login(LoginRequest request) =>
    'onReceivedLoginRequest ${request.realm} ${request.account} '
    '${request.args}';

String _gone(RenderProcessGoneDetail detail) =>
    'onRenderProcessGone ${detail.didCrash} '
    '${detail.rendererPriorityAtExit?.toNativeValue()}';

String _downloadLine(DownloadStartRequest request) =>
    'onDownloadStarting ${request.url} ${request.suggestedFilename} '
    '${request.mimeType} ${request.contentLength}';

PlatformInAppWebViewWidgetCreationParams _webViewParams(
  List<String> log, {
  FutureOr<void> Function()? onDownload,
}) {
  return PlatformInAppWebViewWidgetCreationParams(
    onLoadStart: (controller, url) => log.add('onLoadStart $url'),
    onLoadStop: (controller, url) => log.add('onLoadStop $url'),
    onProgressChanged: (controller, progress) =>
        log.add('onProgressChanged $progress'),
    onTitleChanged: (controller, title) => log.add('onTitleChanged $title'),
    onUpdateVisitedHistory: (controller, url, isReload) =>
        log.add('onUpdateVisitedHistory $url $isReload'),
    onPageCommitVisible: (controller, url) =>
        log.add('onPageCommitVisible $url'),
    onReceivedError: (controller, request, error) =>
        log.add(_error(request, error)),
    onReceivedHttpError: (controller, request, response) =>
        log.add(_httpError(request, response)),
    onConsoleMessage: (controller, message) => log.add(_console(message)),
    onScrollChanged: (controller, x, y) => log.add('onScrollChanged $x $y'),
    onOverScrolled: (controller, x, y, clampedX, clampedY) =>
        log.add('onOverScrolled $x $y $clampedX $clampedY'),
    onZoomScaleChanged: (controller, oldScale, newScale) =>
        log.add('onZoomScaleChanged $oldScale $newScale'),
    onReceivedIcon: (controller, icon) => log.add('onReceivedIcon $icon'),
    onReceivedTouchIconUrl: (controller, url, precomposed) =>
        log.add('onReceivedTouchIconUrl $url $precomposed'),
    onLongPressHitTestResult: (controller, result) => log.add(_hitTest(result)),
    onEnterFullscreen: (controller) => log.add('onEnterFullscreen'),
    onExitFullscreen: (controller) => log.add('onExitFullscreen'),
    onRequestFocus: (controller) => log.add('onRequestFocus'),
    onCloseWindow: (controller) => log.add('onCloseWindow'),
    onGeolocationPermissionsHidePrompt: (controller) =>
        log.add('onGeolocationPermissionsHidePrompt'),
    onPermissionRequestCanceled: (controller, request) =>
        log.add(_permission(request)),
    onReceivedLoginRequest: (controller, request) => log.add(_login(request)),
    onRenderProcessGone: (controller, detail) => log.add(_gone(detail)),
    onDownloadStarting: (controller, request) async {
      log.add(_downloadLine(request));
      await onDownload?.call();
    },
  );
}

class _BrowserEvents extends PlatformInAppBrowserEvents {
  _BrowserEvents(this.log);

  final List<String> log;

  @override
  void onLoadStart(WebUri? url) => log.add('onLoadStart $url');

  @override
  void onLoadStop(WebUri? url) => log.add('onLoadStop $url');

  @override
  void onProgressChanged(int progress) =>
      log.add('onProgressChanged $progress');

  @override
  void onTitleChanged(String? title) => log.add('onTitleChanged $title');

  @override
  void onUpdateVisitedHistory(WebUri? url, bool? isReload) =>
      log.add('onUpdateVisitedHistory $url $isReload');

  @override
  void onPageCommitVisible(WebUri? url) => log.add('onPageCommitVisible $url');

  @override
  void onReceivedError(WebResourceRequest request, WebResourceError error) =>
      log.add(_error(request, error));

  @override
  void onReceivedHttpError(
    WebResourceRequest request,
    WebResourceResponse errorResponse,
  ) => log.add(_httpError(request, errorResponse));

  @override
  void onConsoleMessage(ConsoleMessage consoleMessage) =>
      log.add(_console(consoleMessage));

  @override
  void onScrollChanged(int x, int y) => log.add('onScrollChanged $x $y');

  @override
  void onOverScrolled(int x, int y, bool clampedX, bool clampedY) =>
      log.add('onOverScrolled $x $y $clampedX $clampedY');

  @override
  void onZoomScaleChanged(double oldScale, double newScale) =>
      log.add('onZoomScaleChanged $oldScale $newScale');

  @override
  void onReceivedIcon(Uint8List icon) => log.add('onReceivedIcon $icon');

  @override
  void onReceivedTouchIconUrl(WebUri url, bool precomposed) =>
      log.add('onReceivedTouchIconUrl $url $precomposed');

  @override
  void onLongPressHitTestResult(InAppWebViewHitTestResult hitTestResult) =>
      log.add(_hitTest(hitTestResult));

  @override
  void onEnterFullscreen() => log.add('onEnterFullscreen');

  @override
  void onExitFullscreen() => log.add('onExitFullscreen');

  @override
  void onRequestFocus() => log.add('onRequestFocus');

  @override
  void onCloseWindow() => log.add('onCloseWindow');

  @override
  void onGeolocationPermissionsHidePrompt() =>
      log.add('onGeolocationPermissionsHidePrompt');

  @override
  void onPermissionRequestCanceled(PermissionRequest permissionRequest) =>
      log.add(_permission(permissionRequest));

  @override
  void onReceivedLoginRequest(LoginRequest loginRequest) =>
      log.add(_login(loginRequest));

  @override
  void onRenderProcessGone(RenderProcessGoneDetail detail) =>
      log.add(_gone(detail));

  @override
  FutureOr<void> onDownloadStarting(DownloadStartRequest request) {
    log.add(_downloadLine(request));
  }
}

// Part B: the events that Dart answers.

final _navigationAction = pigeon.AndroidNavigationAction(
  request: pigeon.AndroidURLRequest(
    url: 'https://a.test/x',
    method: 'GET',
    headers: <String?, String?>{'accept': '*/*'},
  ),
  isForMainFrame: true,
  hasGesture: false,
  isRedirect: false,
);

final _createWindowAction = pigeon.AndroidCreateWindowAction(
  request: pigeon.AndroidURLRequest(url: 'https://a.test/popup', method: 'GET'),
  isForMainFrame: true,
  hasGesture: true,
  isRedirect: false,
  windowId: 7,
  isDialog: false,
);

final _protectionSpace = pigeon.AndroidURLProtectionSpace(
  host: 'a.test',
  protocol: 'https',
  realm: 'Secure',
  port: 443,
);

final _httpAuthChallenge = pigeon.AndroidHttpAuthenticationChallenge(
  protectionSpace: _protectionSpace,
  previousFailureCount: 0,
);

final _serverTrustChallenge = pigeon.AndroidServerTrustChallenge(
  protectionSpace: _protectionSpace,
);

final _clientCertChallenge = pigeon.AndroidClientCertChallenge(
  protectionSpace: _protectionSpace,
  keyTypes: <String?>['RSA'],
  principals: <String?>['CN=a.test'],
);

const _audio = 'android.webkit.resource.AUDIO_CAPTURE';
const _video = 'android.webkit.resource.VIDEO_CAPTURE';

int _native(dynamic value) => value.toNativeValue() as int;

/// What the callbacks answer, the same for the WebView params and the
/// InAppBrowser events, and the typed reply that Java must receive.
class _Answers {
  _Answers(this.log);

  final List<String> log;

  JsAlertResponse jsAlert(JsAlertRequest request) {
    log.add(
      'onJsAlert ${request.url} ${request.message} ${request.isMainFrame}',
    );
    return JsAlertResponse(
      message: 'alert reply',
      confirmButtonTitle: 'OK',
      handledByClient: true,
      action: JsAlertResponseAction.CONFIRM,
    );
  }

  JsConfirmResponse jsConfirm(JsConfirmRequest request) {
    log.add(
      'onJsConfirm ${request.url} ${request.message} ${request.isMainFrame}',
    );
    return JsConfirmResponse(
      message: 'confirm reply',
      confirmButtonTitle: 'Yes',
      cancelButtonTitle: 'No',
      handledByClient: true,
      action: JsConfirmResponseAction.CANCEL,
    );
  }

  JsPromptResponse jsPrompt(JsPromptRequest request) {
    log.add(
      'onJsPrompt ${request.url} ${request.message} ${request.defaultValue} '
      '${request.isMainFrame}',
    );
    return JsPromptResponse(
      message: 'prompt reply',
      defaultValue: 'dv',
      confirmButtonTitle: 'Go',
      cancelButtonTitle: 'Stop',
      handledByClient: true,
      value: 'typed',
      action: JsPromptResponseAction.CONFIRM,
    );
  }

  JsBeforeUnloadResponse jsBeforeUnload(JsBeforeUnloadRequest request) {
    log.add('onJsBeforeUnload ${request.url} ${request.message}');
    return JsBeforeUnloadResponse(
      message: 'leave?',
      confirmButtonTitle: 'Leave',
      cancelButtonTitle: 'Stay',
      handledByClient: true,
      action: JsBeforeUnloadResponseAction.CONFIRM,
    );
  }

  bool createWindow(CreateWindowAction action) {
    log.add('onCreateWindow ${action.request.url} ${action.windowId}');
    return true;
  }

  GeolocationPermissionShowPromptResponse geolocation(String origin) {
    log.add('onGeolocationPermissionsShowPrompt $origin');
    return GeolocationPermissionShowPromptResponse(
      origin: origin,
      allow: true,
      retain: true,
    );
  }

  PermissionResponse permission(PermissionRequest request) {
    log.add(
      'onPermissionRequest ${request.origin} '
      '${request.resources.map((e) => e.toNativeValue()).toList()}',
    );
    return PermissionResponse(
      resources: request.resources,
      action: PermissionResponseAction.GRANT,
    );
  }

  NavigationActionPolicy shouldOverride(NavigationAction action) {
    log.add(
      'shouldOverrideUrlLoading ${action.request.url} ${action.request.method} '
      '${action.isForMainFrame}',
    );
    return NavigationActionPolicy.ALLOW;
  }

  HttpAuthResponse httpAuth(HttpAuthenticationChallenge challenge) {
    log.add('onReceivedHttpAuthRequest ${challenge.protectionSpace.host}');
    return HttpAuthResponse(
      username: 'user',
      password: 'secret',
      permanentPersistence: true,
      action: HttpAuthResponseAction.PROCEED,
    );
  }

  ServerTrustAuthResponse serverTrust(ServerTrustChallenge challenge) {
    log.add(
      'onReceivedServerTrustAuthRequest ${challenge.protectionSpace.host}',
    );
    return ServerTrustAuthResponse(
      action: ServerTrustAuthResponseAction.PROCEED,
    );
  }

  ClientCertResponse clientCert(ClientCertChallenge challenge) {
    log.add(
      'onReceivedClientCertRequest ${challenge.protectionSpace.host} '
      '${challenge.keyTypes} ${challenge.principals}',
    );
    return ClientCertResponse(
      certificatePath: '/certs/client.p12',
      certificatePassword: 'pw',
      keyStoreType: 'PKCS12',
      action: ClientCertResponseAction.PROCEED,
    );
  }

  SafeBrowsingResponse safeBrowsing(WebUri url, SafeBrowsingThreat? threat) {
    log.add('onSafeBrowsingHit $url ${threat?.toNativeValue()}');
    return SafeBrowsingResponse(
      report: false,
      action: SafeBrowsingResponseAction.BACK_TO_SAFETY,
    );
  }

  FormResubmissionAction formResubmission(WebUri? url) {
    log.add('onFormResubmission $url');
    return FormResubmissionAction.RESEND;
  }

  WebViewRenderProcessAction unresponsive(WebUri? url) {
    log.add('onRenderProcessUnresponsive $url');
    return WebViewRenderProcessAction.TERMINATE;
  }

  WebViewRenderProcessAction responsive(WebUri? url) {
    log.add('onRenderProcessResponsive $url');
    return WebViewRenderProcessAction.TERMINATE;
  }

  bool printRequest(WebUri? url, PlatformPrintJobController? job) {
    log.add('onPrintRequest $url ${job?.id}');
    return true;
  }

  PlatformInAppWebViewWidgetCreationParams params() =>
      PlatformInAppWebViewWidgetCreationParams(
        onJsAlert: (controller, request) async => jsAlert(request),
        onJsConfirm: (controller, request) async => jsConfirm(request),
        onJsPrompt: (controller, request) async => jsPrompt(request),
        onJsBeforeUnload: (controller, request) async =>
            jsBeforeUnload(request),
        onCreateWindow: (controller, action) async => createWindow(action),
        onGeolocationPermissionsShowPrompt: (controller, origin) async =>
            geolocation(origin),
        onPermissionRequest: (controller, request) async => permission(request),
        shouldOverrideUrlLoading: (controller, action) async =>
            shouldOverride(action),
        onReceivedHttpAuthRequest: (controller, challenge) async =>
            httpAuth(challenge),
        onReceivedServerTrustAuthRequest: (controller, challenge) async =>
            serverTrust(challenge),
        onReceivedClientCertRequest: (controller, challenge) async =>
            clientCert(challenge),
        onSafeBrowsingHit: (controller, url, threat) async =>
            safeBrowsing(url, threat),
        onFormResubmission: (controller, url) async => formResubmission(url),
        onRenderProcessUnresponsive: (controller, url) async =>
            unresponsive(url),
        onRenderProcessResponsive: (controller, url) async => responsive(url),
        onPrintRequest: (controller, url, job) async => printRequest(url, job),
      );
}

class _BrowserReplyEvents extends PlatformInAppBrowserEvents {
  _BrowserReplyEvents(this.answers);

  final _Answers answers;

  @override
  FutureOr<JsAlertResponse?>? onJsAlert(JsAlertRequest request) =>
      answers.jsAlert(request);

  @override
  FutureOr<JsConfirmResponse?>? onJsConfirm(JsConfirmRequest request) =>
      answers.jsConfirm(request);

  @override
  FutureOr<JsPromptResponse?>? onJsPrompt(JsPromptRequest request) =>
      answers.jsPrompt(request);

  @override
  FutureOr<JsBeforeUnloadResponse?>? onJsBeforeUnload(
    JsBeforeUnloadRequest request,
  ) => answers.jsBeforeUnload(request);

  @override
  FutureOr<bool?>? onCreateWindow(CreateWindowAction createWindowAction) =>
      answers.createWindow(createWindowAction);

  @override
  FutureOr<GeolocationPermissionShowPromptResponse?>?
  onGeolocationPermissionsShowPrompt(String origin) =>
      answers.geolocation(origin);

  @override
  FutureOr<PermissionResponse?>? onPermissionRequest(
    PermissionRequest permissionRequest,
  ) => answers.permission(permissionRequest);

  @override
  FutureOr<NavigationActionPolicy?>? shouldOverrideUrlLoading(
    NavigationAction navigationAction,
  ) => answers.shouldOverride(navigationAction);

  @override
  FutureOr<HttpAuthResponse?>? onReceivedHttpAuthRequest(
    HttpAuthenticationChallenge challenge,
  ) => answers.httpAuth(challenge);

  @override
  FutureOr<ServerTrustAuthResponse?>? onReceivedServerTrustAuthRequest(
    ServerTrustChallenge challenge,
  ) => answers.serverTrust(challenge);

  @override
  FutureOr<ClientCertResponse?>? onReceivedClientCertRequest(
    ClientCertChallenge challenge,
  ) => answers.clientCert(challenge);

  @override
  FutureOr<SafeBrowsingResponse?>? onSafeBrowsingHit(
    WebUri url,
    SafeBrowsingThreat? threatType,
  ) => answers.safeBrowsing(url, threatType);

  @override
  FutureOr<FormResubmissionAction?>? onFormResubmission(WebUri? url) =>
      answers.formResubmission(url);

  @override
  FutureOr<WebViewRenderProcessAction?>? onRenderProcessUnresponsive(
    WebUri? url,
  ) => answers.unresponsive(url);

  @override
  FutureOr<WebViewRenderProcessAction?>? onRenderProcessResponsive(
    WebUri? url,
  ) => answers.responsive(url);

  @override
  FutureOr<bool?>? onPrintRequest(
    WebUri? url,
    PlatformPrintJobController? printJobController,
  ) => answers.printRequest(url, printJobController);
}

/// One answered event: what Java sends, the line the callback records and the
/// typed reply that Java must get back.
typedef _ReplyEvent = ({
  String method,
  List<Object?> arguments,
  String log,
  Object? reply,
});

List<_ReplyEvent> _replyEvents() => <_ReplyEvent>[
  (
    method: 'onJsAlert',
    arguments: ['https://a.test/p', 'hi', null],
    log: 'onJsAlert https://a.test/p hi null',
    reply: pigeon.AndroidJsAlertResponse(
      message: 'alert reply',
      confirmButtonTitle: 'OK',
      handledByClient: true,
      action: _native(JsAlertResponseAction.CONFIRM),
    ),
  ),
  (
    method: 'onJsConfirm',
    arguments: ['https://a.test/p', 'sure?', true],
    log: 'onJsConfirm https://a.test/p sure? true',
    reply: pigeon.AndroidJsConfirmResponse(
      message: 'confirm reply',
      confirmButtonTitle: 'Yes',
      cancelButtonTitle: 'No',
      handledByClient: true,
      action: _native(JsConfirmResponseAction.CANCEL),
    ),
  ),
  (
    method: 'onJsPrompt',
    arguments: ['https://a.test/p', 'name?', 'anon', null],
    log: 'onJsPrompt https://a.test/p name? anon null',
    reply: pigeon.AndroidJsPromptResponse(
      message: 'prompt reply',
      defaultValue: 'dv',
      confirmButtonTitle: 'Go',
      cancelButtonTitle: 'Stop',
      handledByClient: true,
      value: 'typed',
      action: _native(JsPromptResponseAction.CONFIRM),
    ),
  ),
  (
    method: 'onJsBeforeUnload',
    arguments: ['https://a.test/p', 'unsaved'],
    log: 'onJsBeforeUnload https://a.test/p unsaved',
    reply: pigeon.AndroidJsBeforeUnloadResponse(
      message: 'leave?',
      confirmButtonTitle: 'Leave',
      cancelButtonTitle: 'Stay',
      handledByClient: true,
      action: _native(JsBeforeUnloadResponseAction.CONFIRM),
    ),
  ),
  (
    method: 'onCreateWindow',
    arguments: [_createWindowAction],
    log: 'onCreateWindow https://a.test/popup 7',
    reply: true,
  ),
  (
    method: 'onGeolocationPermissionsShowPrompt',
    arguments: ['https://a.test'],
    log: 'onGeolocationPermissionsShowPrompt https://a.test',
    reply: pigeon.AndroidGeolocationPermissionShowPromptResponse(
      origin: 'https://a.test',
      allow: true,
      retain: true,
    ),
  ),
  (
    method: 'onPermissionRequest',
    arguments: [
      'https://a.test',
      <String?>[_audio, _video],
    ],
    log: 'onPermissionRequest https://a.test [$_audio, $_video]',
    reply: pigeon.AndroidPermissionResponse(
      resources: <String?>[_audio, _video],
      action: _native(PermissionResponseAction.GRANT),
    ),
  ),
  (
    method: 'shouldOverrideUrlLoading',
    arguments: [_navigationAction],
    log: 'shouldOverrideUrlLoading https://a.test/x GET true',
    reply: _native(NavigationActionPolicy.ALLOW),
  ),
  (
    method: 'onReceivedHttpAuthRequest',
    arguments: [_httpAuthChallenge],
    log: 'onReceivedHttpAuthRequest a.test',
    reply: pigeon.AndroidHttpAuthResponse(
      username: 'user',
      password: 'secret',
      permanentPersistence: true,
      action: _native(HttpAuthResponseAction.PROCEED),
    ),
  ),
  (
    method: 'onReceivedServerTrustAuthRequest',
    arguments: [_serverTrustChallenge],
    log: 'onReceivedServerTrustAuthRequest a.test',
    reply: pigeon.AndroidServerTrustAuthResponse(
      action: _native(ServerTrustAuthResponseAction.PROCEED),
    ),
  ),
  (
    method: 'onReceivedClientCertRequest',
    arguments: [_clientCertChallenge],
    log: 'onReceivedClientCertRequest a.test [RSA] [CN=a.test]',
    reply: pigeon.AndroidClientCertResponse(
      certificatePath: '/certs/client.p12',
      certificatePassword: 'pw',
      keyStoreType: 'PKCS12',
      action: _native(ClientCertResponseAction.PROCEED),
    ),
  ),
  (
    method: 'onSafeBrowsingHit',
    arguments: [
      'https://bad.test',
      _native(SafeBrowsingThreat.SAFE_BROWSING_THREAT_MALWARE),
    ],
    log:
        'onSafeBrowsingHit https://bad.test '
        '${_native(SafeBrowsingThreat.SAFE_BROWSING_THREAT_MALWARE)}',
    reply: pigeon.AndroidSafeBrowsingResponse(
      report: false,
      action: _native(SafeBrowsingResponseAction.BACK_TO_SAFETY),
    ),
  ),
  (
    method: 'onFormResubmission',
    arguments: ['https://a.test/form'],
    log: 'onFormResubmission https://a.test/form',
    reply: _native(FormResubmissionAction.RESEND),
  ),
  (
    method: 'onRenderProcessUnresponsive',
    arguments: ['https://a.test/slow'],
    log: 'onRenderProcessUnresponsive https://a.test/slow',
    reply: _native(WebViewRenderProcessAction.TERMINATE),
  ),
  (
    method: 'onRenderProcessResponsive',
    arguments: [null],
    log: 'onRenderProcessResponsive null',
    reply: _native(WebViewRenderProcessAction.TERMINATE),
  ),
  (
    method: 'onPrintRequest',
    arguments: ['https://a.test/print', 'job-1'],
    log: 'onPrintRequest https://a.test/print job-1',
    reply: true,
  ),
];

final _jsHandlerData = pigeon.AndroidJavaScriptHandlerFunctionData(
  origin: 'https://a.test',
  requestUrl: 'https://a.test/page',
  isMainFrame: true,
  args: '[1,"two",{"k":3}]',
);

// Part C: request interception, context menu and file chooser.

final _interceptResponse = WebResourceResponse(
  contentType: 'text/plain',
  contentEncoding: 'utf-8',
  statusCode: 200,
  reasonPhrase: 'OK',
  headers: <String, String>{'x-test': 'yes'},
  data: Uint8List.fromList([1, 2, 3]),
);

final _fileChooserRequest = pigeon.AndroidShowFileChooserRequest(
  mode: 1,
  acceptTypes: <String?>['image/*', '.pdf'],
  isCaptureEnabled: true,
  title: 'Pick',
  filenameHint: 'photo.png',
);

String _requestLine(String event, WebResourceRequest request) =>
    '$event ${request.url} ${request.method} ${request.isForMainFrame}';

String _fileChooserLine(ShowFileChooserRequest request) =>
    'onShowFileChooser ${request.mode.toNativeValue()} ${request.acceptTypes} '
    '${request.isCaptureEnabled} ${request.title} ${request.filenameHint}';

const _fileChooserLog =
    'onShowFileChooser 1 [image/*, .pdf] true Pick photo.png';

/// The answers of the part C callbacks, for the WebView params.
PlatformInAppWebViewWidgetCreationParams _interceptParams(
  List<String> log, {
  ContextMenu? contextMenu,
}) {
  return PlatformInAppWebViewWidgetCreationParams(
    contextMenu: contextMenu,
    shouldInterceptRequest: (controller, request) async {
      log.add(_requestLine('shouldInterceptRequest', request));
      return _interceptResponse;
    },
    onLoadResourceWithCustomScheme: (controller, request) async {
      log.add(_requestLine('onLoadResourceWithCustomScheme', request));
      return CustomSchemeResponse(
        data: Uint8List.fromList([9, 8]),
        contentType: 'text/html',
        contentEncoding: 'utf-8',
      );
    },
    onShowFileChooser: (controller, request) async {
      log.add(_fileChooserLine(request));
      return ShowFileChooserResponse(
        handledByClient: true,
        filePaths: ['/tmp/a.png', '/tmp/b.png'],
      );
    },
  );
}

/// The same answers, for the InAppBrowser events.
class _BrowserInterceptEvents extends PlatformInAppBrowserEvents {
  _BrowserInterceptEvents(this.log);

  final List<String> log;

  @override
  FutureOr<WebResourceResponse?>? shouldInterceptRequest(
    WebResourceRequest request,
  ) {
    log.add(_requestLine('shouldInterceptRequest', request));
    return _interceptResponse;
  }

  @override
  FutureOr<CustomSchemeResponse?>? onLoadResourceWithCustomScheme(
    WebResourceRequest request,
  ) {
    log.add(_requestLine('onLoadResourceWithCustomScheme', request));
    return CustomSchemeResponse(
      data: Uint8List.fromList([9, 8]),
      contentType: 'text/html',
      contentEncoding: 'utf-8',
    );
  }

  @override
  FutureOr<ShowFileChooserResponse?> onShowFileChooser(
    ShowFileChooserRequest request,
  ) {
    log.add(_fileChooserLine(request));
    return ShowFileChooserResponse(
      handledByClient: true,
      filePaths: ['/tmp/a.png', '/tmp/b.png'],
    );
  }
}

/// The context menu that logs every event, with two items.
ContextMenu _contextMenu(List<String> log) {
  return ContextMenu(
    menuItems: [
      ContextMenuItem(
        id: 5,
        title: 'Share',
        action: () => log.add('action Share'),
      ),
      ContextMenuItem(id: 6, title: 'Copy'),
    ],
    onCreateContextMenu: (hitTestResult) => log.add(
      'onCreateContextMenu ${hitTestResult.type?.toNativeValue()} '
      '${hitTestResult.extra}',
    ),
    onHideContextMenu: () => log.add('onHideContextMenu'),
    onContextMenuActionItemClicked: (item) =>
        log.add('onContextMenuActionItemClicked ${item.id} ${item.title}'),
  );
}

/// The typed replies that Java must receive for the events of
/// [_interceptParams] and [_BrowserInterceptEvents].
final _interceptReplies =
    <({String method, List<Object?> arguments, String log, Object? reply})>[
      (
        method: 'shouldInterceptRequest',
        arguments: [_request],
        log: 'shouldInterceptRequest https://a.test/x GET true',
        reply: pigeon.AndroidWebResourceResponse(
          contentType: 'text/plain',
          contentEncoding: 'utf-8',
          data: Uint8List.fromList([1, 2, 3]),
          headers: <String?, String?>{'x-test': 'yes'},
          statusCode: 200,
          reasonPhrase: 'OK',
        ),
      ),
      (
        method: 'onLoadResourceWithCustomScheme',
        arguments: [_request],
        log: 'onLoadResourceWithCustomScheme https://a.test/x GET true',
        reply: pigeon.AndroidCustomSchemeResponse(
          data: Uint8List.fromList([9, 8]),
          contentType: 'text/html',
          contentEncoding: 'utf-8',
        ),
      ),
      (
        method: 'onShowFileChooser',
        arguments: [_fileChooserRequest],
        log: _fileChooserLog,
        reply: pigeon.AndroidShowFileChooserResponse(
          handledByClient: true,
          filePaths: ['/tmp/a.png', '/tmp/b.png'],
        ),
      ),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var nextId = 9100;

  AndroidInAppWebViewController newController({
    PlatformInAppWebViewWidgetCreationParams? params,
    required int id,
  }) {
    final controller = AndroidInAppWebViewController(
      AndroidInAppWebViewControllerCreationParams(
        id: id,
        webviewParams: params,
      ),
    );
    // A test may dispose the controller itself (a second dispose asserts).
    addTearDown(() {
      if (!controller.disposed) controller.dispose();
    });
    return controller;
  }

  group('WebView params callbacks', () {
    test(
      'every notification reaches its callback with the typed values',
      () async {
        final id = nextId++;
        final log = <String>[];
        newController(id: id, params: _webViewParams(log));

        for (final event in _events()) {
          log.clear();
          final reply = await _send(
            'flutter_inappwebview_$id',
            event.method,
            event.arguments,
          );
          expect(reply, isEmpty, reason: event.method);
          expect(log, [event.expected], reason: event.method);
        }
      },
    );

    test('a Dart Error in a notification callback is printed, not sent', () {
      final id = nextId++;
      newController(
        id: id,
        params: PlatformInAppWebViewWidgetCreationParams(
          onLoadStop: (controller, url) => throw StateError('boom'),
        ),
      );
      final printed = <String>[];

      return runZoned(
        () async {
          final reply = await _send('flutter_inappwebview_$id', 'onLoadStop', [
            'https://a.test',
          ]);

          expect(reply, isEmpty);
          expect(printed.first, contains('boom'));
        },
        zoneSpecification: ZoneSpecification(
          print: (_, _, _, line) => printed.add(line),
        ),
      );
    });

    test('the deprecated WebView find event is accepted and ignored', () async {
      final id = nextId++;
      final log = <String>[];
      newController(id: id, params: _webViewParams(log));

      final reply = await _send(
        'flutter_inappwebview_$id',
        'onFindResultReceived',
        [1, 3, true],
      );

      expect(reply, isEmpty);
      expect(log, isEmpty);
    });

    test('without callbacks every event is acknowledged and ignored', () async {
      final id = nextId++;
      newController(id: id, params: PlatformInAppWebViewWidgetCreationParams());

      for (final event in _events()) {
        expect(
          await _send(
            'flutter_inappwebview_$id',
            event.method,
            event.arguments,
          ),
          isEmpty,
          reason: event.method,
        );
      }
    });

    test('a controller without params ignores the events too', () async {
      final id = nextId++;
      newController(id: id);

      expect(
        await _send('flutter_inappwebview_$id', 'onLoadStart', [
          'https://a.test',
        ]),
        isEmpty,
      );
    });

    test(
      'onDownloadStarting waits for the callback and reports its error',
      () async {
        final id = nextId++;
        final log = <String>[];
        final release = Completer<void>();
        newController(
          id: id,
          params: _webViewParams(log, onDownload: () => release.future),
        );

        final replyFuture = _send(
          'flutter_inappwebview_$id',
          'onDownloadStarting',
          [_download],
        );
        var replied = false;
        unawaited(replyFuture.then((_) => replied = true));
        await Future<void>.delayed(Duration.zero);
        expect(log, hasLength(1));
        expect(replied, isFalse);

        release.complete();
        expect(await replyFuture, isEmpty);
      },
    );

    test(
      'a failing onDownloadStarting callback sends a Pigeon error',
      () async {
        final id = nextId++;
        final controller = newController(
          id: id,
          params: PlatformInAppWebViewWidgetCreationParams(
            onDownloadStarting: (controller, request) =>
                throw PlatformException(code: 'boom', message: 'failed'),
          ),
        );
        expect(controller, isNotNull);

        final reply = await _send(
          'flutter_inappwebview_$id',
          'onDownloadStarting',
          [_download],
        );

        expect(reply, ['boom', 'failed', null]);
      },
    );
  });

  group('lifecycle', () {
    test('dispose clears the typed handler', () async {
      final id = nextId++;
      final log = <String>[];
      final controller = newController(id: id, params: _webViewParams(log));

      controller.dispose();

      expect(
        await _send('flutter_inappwebview_$id', 'onLoadStop', [
          'https://a.test',
        ]),
        isNull,
      );
      expect(log, isEmpty);
    });

    test(
      'a keep alive dispose keeps the handler but ignores the events',
      () async {
        final id = nextId++;
        final log = <String>[];
        final controller = newController(id: id, params: _webViewParams(log));

        controller.dispose(isKeepAlive: true);

        expect(
          await _send('flutter_inappwebview_$id', 'onLoadStop', [
            'https://a.test',
          ]),
          isEmpty,
        );
        expect(log, isEmpty);
      },
    );

    test(
      'a new controller with the same id replaces the registration',
      () async {
        final id = nextId++;
        final oldLog = <String>[];
        final newLog = <String>[];
        final old = newController(id: id, params: _webViewParams(oldLog));
        old.dispose(isKeepAlive: true);
        newController(id: id, params: _webViewParams(newLog));

        await _send('flutter_inappwebview_$id', 'onLoadStop', [
          'https://a.test',
        ]);

        expect(oldLog, isEmpty);
        expect(newLog, ['onLoadStop https://a.test']);
      },
    );
  });

  group('InAppBrowser events', () {
    Future<(AndroidInAppBrowser, String)> openBrowser(
      List<String> log, [
      PlatformInAppBrowserEvents? events,
    ]) async {
      final channel = BasicMessageChannel<Object?>(
        '$_browserManagerPrefix.open',
        browser_pigeon.InAppBrowserManagerHostApi.pigeonChannelCodec,
      );
      _messenger.setMockDecodedMessageHandler<Object?>(
        channel,
        (message) async => <Object?>[null],
      );
      addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
      final browser = AndroidInAppBrowser(AndroidInAppBrowserCreationParams());
      browser.eventHandler = events ?? _BrowserEvents(log);
      await browser.openUrlRequest(
        urlRequest: URLRequest(url: WebUri('https://example.com')),
      );
      // A second dispose is harmless (the test may dispose the browser).
      addTearDown(browser.dispose);
      return (browser, 'flutter_inappbrowser_${browser.id}');
    }

    test('every notification reaches the browser events', () async {
      final log = <String>[];
      final (browser, suffix) = await openBrowser(log);
      expect(browser.isOpened(), isTrue);

      for (final event in _events()) {
        log.clear();
        final reply = await _send(suffix, event.method, event.arguments);
        expect(reply, isEmpty, reason: event.method);
        expect(log, [event.expected], reason: event.method);
      }
    });

    test(
      'the events are not sent on the WebView channel of the same id',
      () async {
        final log = <String>[];
        final (browser, _) = await openBrowser(log);

        expect(
          await _send('flutter_inappwebview_${browser.id}', 'onLoadStop', [
            'https://a.test',
          ]),
          isNull,
        );
        expect(log, isEmpty);
      },
    );

    test('disposing the browser clears the typed handler', () async {
      final log = <String>[];
      final (browser, suffix) = await openBrowser(log);

      browser.dispose();

      expect(await _send(suffix, 'onLoadStop', ['https://a.test']), isNull);
      expect(log, isEmpty);
    });

    test('every answered event reaches the browser events', () async {
      final log = <String>[];
      final (_, suffix) = await openBrowser(
        log,
        _BrowserReplyEvents(_Answers(log)),
      );

      for (final event in _replyEvents()) {
        log.clear();
        final reply = await _send(suffix, event.method, event.arguments);
        expect(reply, [event.reply], reason: event.method);
        expect(log, [event.log], reason: event.method);
      }
    });

    test('a browser without answers replies null to every event', () async {
      final log = <String>[];
      final (_, suffix) = await openBrowser(log);

      for (final event in _replyEvents()) {
        expect(await _send(suffix, event.method, event.arguments), [
          null,
        ], reason: event.method);
      }
      expect(log, isEmpty);
    });
  });

  group('answered events of the WebView params', () {
    test('every event reaches its callback and the reply is typed', () async {
      final id = nextId++;
      final log = <String>[];
      newController(id: id, params: _Answers(log).params());

      for (final event in _replyEvents()) {
        log.clear();
        final reply = await _send(
          'flutter_inappwebview_$id',
          event.method,
          event.arguments,
        );
        expect(reply, [event.reply], reason: event.method);
        expect(log, [event.log], reason: event.method);
      }
    });

    test('without callbacks every event replies null', () async {
      final id = nextId++;
      newController(id: id, params: PlatformInAppWebViewWidgetCreationParams());

      for (final event in _replyEvents()) {
        expect(
          await _send(
            'flutter_inappwebview_$id',
            event.method,
            event.arguments,
          ),
          [null],
          reason: event.method,
        );
      }
    });

    test('a controller without params replies null too', () async {
      final id = nextId++;
      newController(id: id);

      expect(
        await _send('flutter_inappwebview_$id', 'onJsAlert', [
          'https://a.test',
          'hi',
          null,
        ]),
        [null],
      );
    });

    test('callbacks that answer null reply null', () async {
      final id = nextId++;
      newController(
        id: id,
        params: PlatformInAppWebViewWidgetCreationParams(
          onJsAlert: (controller, request) => null,
          shouldOverrideUrlLoading: (controller, action) async => null,
          onPermissionRequest: (controller, request) async => null,
          onPrintRequest: (controller, url, job) async => null,
          onCreateWindow: (controller, action) async => null,
        ),
      );

      for (final method in const [
        'onJsAlert',
        'shouldOverrideUrlLoading',
        'onPermissionRequest',
        'onPrintRequest',
        'onCreateWindow',
      ]) {
        final event = _replyEvents().firstWhere((e) => e.method == method);
        expect(
          await _send('flutter_inappwebview_$id', method, event.arguments),
          [null],
          reason: method,
        );
      }
    });

    test(
      'a callback that throws a PlatformException sends the error',
      () async {
        final id = nextId++;
        newController(
          id: id,
          params: PlatformInAppWebViewWidgetCreationParams(
            onJsConfirm: (controller, request) =>
                throw PlatformException(code: 'boom', message: 'failed'),
          ),
        );

        final reply = await _send('flutter_inappwebview_$id', 'onJsConfirm', [
          'https://a.test',
          'sure?',
          null,
        ]);

        expect(reply, ['boom', 'failed', null]);
      },
    );

    test('a callback that throws an Exception sends the code error', () async {
      final id = nextId++;
      newController(
        id: id,
        params: PlatformInAppWebViewWidgetCreationParams(
          onReceivedHttpAuthRequest: (controller, challenge) =>
              throw Exception('nope'),
        ),
      );

      final reply = await _send(
        'flutter_inappwebview_$id',
        'onReceivedHttpAuthRequest',
        [_httpAuthChallenge],
      );

      expect(reply, ['error', 'Exception: nope', null]);
    });

    test('a Dart Error in a callback is swallowed as a null reply', () async {
      final id = nextId++;
      newController(
        id: id,
        params: PlatformInAppWebViewWidgetCreationParams(
          shouldOverrideUrlLoading: (controller, action) =>
              throw StateError('bug'),
        ),
      );

      final reply = await _send(
        'flutter_inappwebview_$id',
        'shouldOverrideUrlLoading',
        [_navigationAction],
      );

      expect(reply, [null]);
    });

    test(
      'a keep alive dispose replies null without running callbacks',
      () async {
        final id = nextId++;
        final log = <String>[];
        final controller = newController(
          id: id,
          params: _Answers(log).params(),
        );
        final event = _replyEvents().first;

        controller.dispose(isKeepAlive: true);

        expect(
          await _send(
            'flutter_inappwebview_$id',
            event.method,
            event.arguments,
          ),
          [null],
        );
        expect(log, isEmpty);
      },
    );

    test('dispose clears the handler of the answered events', () async {
      final id = nextId++;
      final log = <String>[];
      final controller = newController(id: id, params: _Answers(log).params());
      final event = _replyEvents().first;

      controller.dispose();

      expect(
        await _send('flutter_inappwebview_$id', event.method, event.arguments),
        isNull,
      );
      expect(log, isEmpty);
    });
  });

  group('JavaScript handlers', () {
    Future<List<Object?>?> call(int id, String name, [String? args]) =>
        _send('flutter_inappwebview_$id', 'onCallJsHandler', [
          name,
          pigeon.AndroidJavaScriptHandlerFunctionData(
            origin: _jsHandlerData.origin,
            requestUrl: _jsHandlerData.requestUrl,
            isMainFrame: _jsHandlerData.isMainFrame,
            args: args ?? _jsHandlerData.args,
          ),
        ]);

    test(
      'a registered handler gets the decoded args and replies JSON',
      () async {
        final id = nextId++;
        final controller = newController(
          id: id,
          params: PlatformInAppWebViewWidgetCreationParams(),
        );
        List<dynamic>? received;
        controller.addJavaScriptHandler(
          handlerName: 'echo',
          callback: (List<dynamic> args) {
            received = args;
            return <String, Object?>{'sum': 3, 'args': args.length};
          },
        );

        final reply = await call(id, 'echo');

        expect(received, [
          1,
          'two',
          {'k': 3},
        ]);
        expect(reply, ['{"sum":3,"args":3}']);
      },
    );

    test(
      'a handler with a data function receives the origin and frame',
      () async {
        final id = nextId++;
        final controller = newController(
          id: id,
          params: PlatformInAppWebViewWidgetCreationParams(),
        );
        JavaScriptHandlerFunctionData? received;
        controller.addJavaScriptHandler(
          handlerName: 'withData',
          callback: (JavaScriptHandlerFunctionData data) {
            received = data;
            return null;
          },
        );

        final reply = await call(id, 'withData');

        expect(received?.origin.toString(), 'https://a.test');
        expect(received?.requestUrl.toString(), 'https://a.test/page');
        expect(received?.isMainFrame, isTrue);
        expect(received?.args, [
          1,
          'two',
          {'k': 3},
        ]);
        expect(reply, ['null']);
      },
    );

    test('an unknown handler replies null', () async {
      final id = nextId++;
      newController(id: id, params: PlatformInAppWebViewWidgetCreationParams());

      expect(await call(id, 'missing'), [null]);
    });

    test('a handler that throws sends an error reply', () async {
      final id = nextId++;
      final controller = newController(
        id: id,
        params: PlatformInAppWebViewWidgetCreationParams(),
      );
      controller.addJavaScriptHandler(
        handlerName: 'fails',
        callback: (List<dynamic> args) => throw Exception('bad input'),
      );

      expect(await call(id, 'fails'), ['error', 'Exception: bad input', null]);
    });

    test('the internal onLoadResource handler reaches the callback', () async {
      final id = nextId++;
      final log = <String>[];
      newController(
        id: id,
        params: PlatformInAppWebViewWidgetCreationParams(
          onLoadResource: (controller, resource) =>
              log.add('onLoadResource ${resource.url} ${resource.duration}'),
        ),
      );

      final reply = await call(
        id,
        'onLoadResource',
        '[{"url":"https://a.test/r.png","initiatorType":"img",'
            '"startTime":1,"duration":2}]',
      );

      expect(reply, [null]);
      expect(log, ['onLoadResource https://a.test/r.png 2.0']);
    });

    test('the handler of an InAppBrowser id is not reachable on the WebView '
        'channel of the same id', () async {
      final id = nextId++;
      newController(id: id, params: PlatformInAppWebViewWidgetCreationParams());

      expect(
        await _send('flutter_inappbrowser_$id', 'onCallJsHandler', [
          'echo',
          _jsHandlerData,
        ]),
        isNull,
      );
    });
  });

  /// Opens an InAppBrowser (the native `open` is mocked) and returns it with
  /// the suffix of its WebView events.
  Future<(AndroidInAppBrowser, String)> openBrowserWith(
    PlatformInAppBrowserEvents events, {
    ContextMenu? contextMenu,
  }) async {
    final channel = BasicMessageChannel<Object?>(
      '$_browserManagerPrefix.open',
      browser_pigeon.InAppBrowserManagerHostApi.pigeonChannelCodec,
    );
    _messenger.setMockDecodedMessageHandler<Object?>(
      channel,
      (message) async => <Object?>[null],
    );
    addTearDown(() => _messenger.setMockDecodedMessageHandler(channel, null));
    final browser = AndroidInAppBrowser(
      AndroidInAppBrowserCreationParams(contextMenu: contextMenu),
    );
    browser.eventHandler = events;
    await browser.openUrlRequest(
      urlRequest: URLRequest(url: WebUri('https://example.com')),
    );
    addTearDown(browser.dispose);
    return (browser, 'flutter_inappbrowser_${browser.id}');
  }

  group('request interception and file chooser', () {
    test('the WebView params answer with the typed reply', () async {
      final id = nextId++;
      final log = <String>[];
      newController(id: id, params: _interceptParams(log));

      for (final event in _interceptReplies) {
        log.clear();
        final reply = await _send(
          'flutter_inappwebview_$id',
          event.method,
          event.arguments,
        );
        expect(reply, [event.reply], reason: event.method);
        expect(log, [event.log], reason: event.method);
      }
    });

    test('the InAppBrowser events answer with the typed reply', () async {
      final log = <String>[];
      final (_, suffix) = await openBrowserWith(_BrowserInterceptEvents(log));

      for (final event in _interceptReplies) {
        log.clear();
        final reply = await _send(suffix, event.method, event.arguments);
        expect(reply, [event.reply], reason: event.method);
        expect(log, [event.log], reason: event.method);
      }
    });

    test('without callbacks the WebView replies null', () async {
      final id = nextId++;
      newController(id: id, params: PlatformInAppWebViewWidgetCreationParams());

      for (final event in _interceptReplies) {
        expect(
          await _send(
            'flutter_inappwebview_$id',
            event.method,
            event.arguments,
          ),
          [null],
          reason: event.method,
        );
      }
    });

    test('an InAppBrowser without answers replies null', () async {
      final (_, suffix) = await openBrowserWith(_BrowserEvents([]));

      for (final event in _interceptReplies) {
        expect(await _send(suffix, event.method, event.arguments), [
          null,
        ], reason: event.method);
      }
    });

    test('callbacks that answer null reply null', () async {
      final id = nextId++;
      newController(
        id: id,
        params: PlatformInAppWebViewWidgetCreationParams(
          shouldInterceptRequest: (controller, request) => null,
          onLoadResourceWithCustomScheme: (controller, request) => null,
          onShowFileChooser: (controller, request) => null,
        ),
      );

      for (final event in _interceptReplies) {
        expect(
          await _send(
            'flutter_inappwebview_$id',
            event.method,
            event.arguments,
          ),
          [null],
          reason: event.method,
        );
      }
    });

    test('the typed payloads reach the callbacks field by field', () async {
      final id = nextId++;
      final seen = <String, Object?>{};
      newController(
        id: id,
        params: PlatformInAppWebViewWidgetCreationParams(
          onReceivedHttpAuthRequest: (controller, challenge) {
            seen['http'] = challenge;
            return null;
          },
          onReceivedServerTrustAuthRequest: (controller, challenge) {
            seen['trust'] = challenge;
            return null;
          },
          onReceivedClientCertRequest: (controller, challenge) {
            seen['cert'] = challenge;
            return null;
          },
          onDownloadStarting: (controller, request) {
            seen['download'] = request;
          },
          onCreateWindow: (controller, action) {
            seen['window'] = action;
            return null;
          },
          shouldOverrideUrlLoading: (controller, action) {
            seen['navigation'] = action;
            return null;
          },
          onReceivedHttpError: (controller, request, response) {
            seen['httpErrorRequest'] = request;
            seen['httpErrorResponse'] = response;
          },
          onShowFileChooser: (controller, request) {
            seen['chooser'] = request;
            return null;
          },
        ),
      );
      final suffix = 'flutter_inappwebview_$id';

      final trustSpace = pigeon.AndroidURLProtectionSpace(
        host: 'secure.test',
        protocol: 'https',
        port: 8443,
        sslCertificate: pigeon.AndroidSslCertificate(
          issuedBy: pigeon.AndroidSslCertificateDName(
            cName: 'issuer-c',
            dName: 'issuer-d',
            oName: 'issuer-o',
            uName: 'issuer-u',
          ),
          issuedTo: pigeon.AndroidSslCertificateDName(
            cName: 'subject-c',
            dName: 'subject-d',
            oName: 'subject-o',
            uName: 'subject-u',
          ),
          validNotAfterDate: 2000000,
          validNotBeforeDate: 1000000,
        ),
        sslError: pigeon.AndroidSslError(
          code: SslErrorType.EXPIRED.toNativeValue(),
          message: 'The certificate has expired',
        ),
      );

      await _send(suffix, 'onReceivedServerTrustAuthRequest', [
        pigeon.AndroidServerTrustChallenge(protectionSpace: trustSpace),
      ]);
      final trust = seen['trust']! as ServerTrustChallenge;
      expect(trust.protectionSpace.host, 'secure.test');
      expect(trust.protectionSpace.protocol, 'https');
      expect(trust.protectionSpace.realm, isNull);
      expect(trust.protectionSpace.port, 8443);
      expect(trust.protectionSpace.sslError?.code, SslErrorType.EXPIRED);
      expect(
        trust.protectionSpace.sslError?.message,
        'The certificate has expired',
      );
      final certificate = trust.protectionSpace.sslCertificate!;
      expect(certificate.issuedBy?.CName, 'issuer-c');
      expect(certificate.issuedBy?.UName, 'issuer-u');
      expect(certificate.issuedTo?.DName, 'subject-d');
      expect(
        certificate.validNotAfterDate,
        DateTime.fromMillisecondsSinceEpoch(2000000),
      );
      expect(
        certificate.validNotBeforeDate,
        DateTime.fromMillisecondsSinceEpoch(1000000),
      );

      await _send(suffix, 'onReceivedHttpAuthRequest', [
        pigeon.AndroidHttpAuthenticationChallenge(
          protectionSpace: _protectionSpace,
          previousFailureCount: 2,
          proposedCredential: pigeon.AndroidURLCredential(
            username: 'proposed',
            password: 'pw',
          ),
        ),
      ]);
      final http = seen['http']! as HttpAuthenticationChallenge;
      expect(http.previousFailureCount, 2);
      expect(http.proposedCredential?.username, 'proposed');
      expect(http.proposedCredential?.password, 'pw');
      expect(http.protectionSpace.realm, 'Secure');
      expect(http.protectionSpace.sslCertificate, isNull);
      expect(http.protectionSpace.sslError, isNull);

      await _send(suffix, 'onReceivedClientCertRequest', [
        pigeon.AndroidClientCertChallenge(protectionSpace: _protectionSpace),
      ]);
      final cert = seen['cert']! as ClientCertChallenge;
      expect(cert.principals, isNull);
      expect(cert.keyTypes, isNull);

      await _send(suffix, 'onDownloadStarting', [
        pigeon.AndroidDownloadStartRequest(
          url: 'https://a.test/f',
          contentLength: 5000000000,
        ),
      ]);
      final download = seen['download']! as DownloadStartRequest;
      expect(download.url.toString(), 'https://a.test/f');
      expect(download.userAgent, isNull);
      expect(download.contentDisposition, isNull);
      expect(download.mimeType, isNull);
      expect(download.contentLength, 5000000000);
      expect(download.suggestedFilename, isNull);

      await _send(suffix, 'onCreateWindow', [_createWindowAction]);
      final window = seen['window']! as CreateWindowAction;
      expect(window.request.url.toString(), 'https://a.test/popup');
      expect(window.windowId, 7);
      expect(window.isDialog, false);
      expect(window.hasGesture, true);
      expect(window.isForMainFrame, true);
      expect(window.isRedirect, false);
      expect(window.windowFeatures, isNull);

      await _send(suffix, 'shouldOverrideUrlLoading', [_navigationAction]);
      final navigation = seen['navigation']! as NavigationAction;
      expect(navigation.request.url.toString(), 'https://a.test/x');
      expect(navigation.request.method, 'GET');
      expect(navigation.request.headers, {'accept': '*/*'});
      expect(navigation.isForMainFrame, true);
      expect(navigation.hasGesture, false);
      expect(navigation.isRedirect, false);
      expect(navigation.navigationType, isNull);

      await _send(suffix, 'onReceivedHttpError', [
        pigeon.AndroidWebResourceRequest(
          url: 'https://a.test/gone',
          isRedirect: true,
          hasGesture: true,
          isForMainFrame: false,
        ),
        pigeon.AndroidWebResourceResponse(
          statusCode: 500,
          data: Uint8List.fromList([7, 8]),
          contentType: 'text/plain',
          contentEncoding: 'utf-8',
        ),
      ]);
      final errorRequest = seen['httpErrorRequest']! as WebResourceRequest;
      expect(errorRequest.url.toString(), 'https://a.test/gone');
      expect(errorRequest.method, isNull);
      expect(errorRequest.headers, isNull);
      expect(errorRequest.isRedirect, true);
      expect(errorRequest.hasGesture, true);
      expect(errorRequest.isForMainFrame, false);
      final errorResponse = seen['httpErrorResponse']! as WebResourceResponse;
      expect(errorResponse.statusCode, 500);
      expect(errorResponse.data, Uint8List.fromList([7, 8]));
      expect(errorResponse.contentType, 'text/plain');
      expect(errorResponse.reasonPhrase, isNull);
      expect(errorResponse.headers, isNull);

      await _send(suffix, 'onShowFileChooser', [_fileChooserRequest]);
      final chooser = seen['chooser']! as ShowFileChooserRequest;
      expect(chooser.mode, ShowFileChooserRequestMode.OPEN_MULTIPLE);
      expect(chooser.acceptTypes, ['image/*', '.pdf']);
      expect(chooser.isCaptureEnabled, true);
      expect(chooser.title, 'Pick');
      expect(chooser.filenameHint, 'photo.png');
    });

    test(
      'the deprecated androidShouldInterceptRequest still answers',
      () async {
        final id = nextId++;
        newController(
          id: id,
          params: PlatformInAppWebViewWidgetCreationParams(
            // ignore: deprecated_member_use
            androidShouldInterceptRequest: (controller, request) async =>
                WebResourceResponse(
                  contentType: 'text/css',
                  statusCode: 201,
                  reasonPhrase: 'Created',
                ),
          ),
        );

        final reply = await _send(
          'flutter_inappwebview_$id',
          'shouldInterceptRequest',
          [_request],
        );

        final response = reply!.single! as pigeon.AndroidWebResourceResponse;
        expect(response.contentType, 'text/css');
        expect(response.statusCode, 201);
        expect(response.reasonPhrase, 'Created');
        expect(response.data, isNull);
      },
    );

    test('a callback that throws an Exception sends the code error', () async {
      final id = nextId++;
      newController(
        id: id,
        params: PlatformInAppWebViewWidgetCreationParams(
          shouldInterceptRequest: (controller, request) =>
              throw Exception('nope'),
        ),
      );

      final reply = await _send(
        'flutter_inappwebview_$id',
        'shouldInterceptRequest',
        [_request],
      );

      expect(reply, ['error', 'Exception: nope', null]);
    });

    test('a Dart Error in a callback is swallowed as a null reply', () async {
      final id = nextId++;
      newController(
        id: id,
        params: PlatformInAppWebViewWidgetCreationParams(
          onShowFileChooser: (controller, request) => throw StateError('bug'),
        ),
      );

      final reply = await _send(
        'flutter_inappwebview_$id',
        'onShowFileChooser',
        [_fileChooserRequest],
      );

      expect(reply, [null]);
    });

    test(
      'a file chooser reply without handledByClient keeps the default',
      () async {
        final id = nextId++;
        newController(
          id: id,
          params: PlatformInAppWebViewWidgetCreationParams(
            onShowFileChooser: (controller, request) =>
                ShowFileChooserResponse(handledByClient: false),
          ),
        );

        final reply = await _send(
          'flutter_inappwebview_$id',
          'onShowFileChooser',
          [_fileChooserRequest],
        );

        expect(reply, [
          pigeon.AndroidShowFileChooserResponse(handledByClient: false),
        ]);
      },
    );

    test(
      'a keep alive dispose replies null without running callbacks',
      () async {
        final id = nextId++;
        final log = <String>[];
        final controller = newController(id: id, params: _interceptParams(log));

        controller.dispose(isKeepAlive: true);

        for (final event in _interceptReplies) {
          expect(
            await _send(
              'flutter_inappwebview_$id',
              event.method,
              event.arguments,
            ),
            [null],
            reason: event.method,
          );
        }
        expect(log, isEmpty);
      },
    );

    test('dispose clears the handlers of every part C event', () async {
      final id = nextId++;
      final log = <String>[];
      final controller = newController(id: id, params: _interceptParams(log));

      controller.dispose();

      for (final event in _interceptReplies) {
        expect(
          await _send(
            'flutter_inappwebview_$id',
            event.method,
            event.arguments,
          ),
          isNull,
          reason: event.method,
        );
      }
      expect(
        await _send('flutter_inappwebview_$id', 'onHideContextMenu'),
        isNull,
      );
      expect(log, isEmpty);
    });
  });

  group('context menu events', () {
    final hit = pigeon.AndroidHitTestResult(
      type: _emailType,
      extra: 'mailto:x@a.test',
    );

    test('the WebView context menu receives every event', () async {
      final id = nextId++;
      final log = <String>[];
      newController(
        id: id,
        params: _interceptParams(log, contextMenu: _contextMenu(log)),
      );
      const suffix = 'flutter_inappwebview_';

      expect(await _send('$suffix$id', 'onCreateContextMenu', [hit]), isEmpty);
      expect(await _send('$suffix$id', 'onHideContextMenu'), isEmpty);
      expect(
        await _send('$suffix$id', 'onContextMenuActionItemClicked', [
          5,
          5,
          'Share',
        ]),
        isEmpty,
      );
      expect(
        await _send('$suffix$id', 'onContextMenuActionItemClicked', [
          99,
          99,
          'Other',
        ]),
        isEmpty,
      );

      expect(log, [
        'onCreateContextMenu $_emailType mailto:x@a.test',
        'onHideContextMenu',
        'action Share',
        'onContextMenuActionItemClicked 5 Share',
        'onContextMenuActionItemClicked 99 Other',
      ]);
    });

    test('an item that is not in the menu is built from the event', () async {
      final id = nextId++;
      ContextMenuItem? clicked;
      newController(
        id: id,
        params: PlatformInAppWebViewWidgetCreationParams(
          contextMenu: ContextMenu(
            onContextMenuActionItemClicked: (item) => clicked = item,
          ),
        ),
      );

      await _send(
        'flutter_inappwebview_$id',
        'onContextMenuActionItemClicked',
        [42, 42, 'System item'],
      );

      expect(clicked?.id, 42);
      expect(clicked?.title, 'System item');
      // ignore: deprecated_member_use
      expect(clicked?.androidId, 42);
      expect(clicked?.action, isNull);
    });

    test('a null title becomes an empty one', () async {
      final id = nextId++;
      ContextMenuItem? clicked;
      newController(
        id: id,
        params: PlatformInAppWebViewWidgetCreationParams(
          contextMenu: ContextMenu(
            onContextMenuActionItemClicked: (item) => clicked = item,
          ),
        ),
      );

      await _send(
        'flutter_inappwebview_$id',
        'onContextMenuActionItemClicked',
        [7, 7, null],
      );

      expect(clicked?.title, '');
    });

    test('the InAppBrowser context menu receives every event', () async {
      final log = <String>[];
      final (_, suffix) = await openBrowserWith(
        _BrowserEvents(log),
        contextMenu: _contextMenu(log),
      );

      expect(await _send(suffix, 'onCreateContextMenu', [hit]), isEmpty);
      expect(await _send(suffix, 'onHideContextMenu'), isEmpty);
      expect(
        await _send(suffix, 'onContextMenuActionItemClicked', [6, 6, 'Copy']),
        isEmpty,
      );

      expect(log, [
        'onCreateContextMenu $_emailType mailto:x@a.test',
        'onHideContextMenu',
        'onContextMenuActionItemClicked 6 Copy',
      ]);
    });

    test('without a context menu the events are ignored', () async {
      final id = nextId++;
      final log = <String>[];
      newController(id: id, params: _webViewParams(log));
      const suffix = 'flutter_inappwebview_';

      expect(await _send('$suffix$id', 'onCreateContextMenu', [hit]), isEmpty);
      expect(await _send('$suffix$id', 'onHideContextMenu'), isEmpty);
      expect(
        await _send('$suffix$id', 'onContextMenuActionItemClicked', [
          1,
          1,
          'x',
        ]),
        isEmpty,
      );
      expect(log, isEmpty);
    });

    test('a keep alive dispose ignores the context menu events', () async {
      final id = nextId++;
      final log = <String>[];
      final controller = newController(
        id: id,
        params: _interceptParams(log, contextMenu: _contextMenu(log)),
      );

      controller.dispose(isKeepAlive: true);

      expect(
        await _send('flutter_inappwebview_$id', 'onCreateContextMenu', [hit]),
        isEmpty,
      );
      expect(log, isEmpty);
    });
  });
}
