import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_ios/src/find_interaction/find_interaction_controller.dart';
import 'package:flutter_inappwebview_ios/src/in_app_webview/in_app_webview_controller.dart';
import 'package:flutter_inappwebview_ios/src/pull_to_refresh/pull_to_refresh_controller.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

///{@macro flutter_inappwebview_platform_interface.PlatformHeadlessInAppWebView}
class IOSHeadlessInAppWebView extends PlatformHeadlessInAppWebView {
  static final _managerApi = pigeon.HeadlessWebViewManagerHostApi();
  static final IOSHeadlessInAppWebView _staticValue = IOSHeadlessInAppWebView(
    const IOSHeadlessInAppWebViewCreationParams(),
  );

  String _id = IdGenerator.generate();

  @override
  String get id => _id;

  String get _channelName => 'com.pichillilorenzo/flutter_headless_inappwebview_$id';

  pigeon.HeadlessWebViewHostApi? _hostApi;
  Future<void>? _pendingRun;
  Future<void>? _pendingDispose;
  bool _running = false;
  bool _creationReported = false;
  bool _wasTransferred = false;

  IOSInAppWebViewController? _webViewController;

  dynamic _controllerFromPlatform;

  /// Constructs a [IOSHeadlessInAppWebView].
  IOSHeadlessInAppWebView(PlatformHeadlessInAppWebViewCreationParams params)
    : super.implementation(
        params is IOSHeadlessInAppWebViewCreationParams
            ? params
            : IOSHeadlessInAppWebViewCreationParams.fromPlatformHeadlessInAppWebViewCreationParams(params),
      );

  factory IOSHeadlessInAppWebView.static() {
    return _staticValue;
  }

  @override
  IOSInAppWebViewController? get webViewController => _webViewController;

  IOSHeadlessInAppWebViewCreationParams get _iosParams => params as IOSHeadlessInAppWebViewCreationParams;

  @override
  Future<void> dispose() {
    if (_hostApi == null && _pendingRun == null) return Future<void>.value();
    return _pendingDispose ??= Future<void>.sync(_dispose).whenComplete(() => _pendingDispose = null);
  }

  Future<void> _dispose() async {
    await _pendingRun;
    final api = _hostApi;
    if (api == null) return;
    await api.dispose();
    if (identical(_hostApi, api)) _releaseSession();
  }

  @override
  Future<Size?> getSize() async {
    if (!isRunning()) return null;
    final size = await _hostApi?.getSize();
    return size == null ? null : Size(size.width, size.height);
  }

  @override
  bool isRunning() => _running && _pendingDispose == null;

  @override
  Future<void> run() {
    final pendingRun = _pendingRun;
    if (pendingRun != null) return pendingRun;
    if (_running) return Future<void>.value();
    return _pendingRun = Future<void>.microtask(_run).whenComplete(() => _pendingRun = null);
  }

  Future<void> _run() async {
    if (_wasTransferred) {
      // The previous ID still belongs to the WebView adopted by the widget.
      _id = IdGenerator.generate();
      _wasTransferred = false;
    }
    final settings = params.initialSettings ?? InAppWebViewSettings();
    _inferInitialSettings(settings);

    final creationParams = <String, Object?>{
      'initialUrlRequest': params.initialUrlRequest?.toMap(),
      'initialFile': params.initialFile,
      'initialData': params.initialData?.toMap(),
      'initialSettings': settings.toMap(),
      'contextMenu': params.contextMenu?.toMap() ?? <String, Object?>{},
      'windowId': params.windowId,
      'initialUserScripts': [
        for (final script in params.initialUserScripts ?? const <UserScript>[]) script.toMap(),
      ],
      'pullToRefreshSettings':
          (_iosParams.pullToRefreshController?.params.settings ?? PullToRefreshSettings(enabled: false))
              .toMap(),
    };
    final api = pigeon.HeadlessWebViewHostApi(messageChannelSuffix: _channelName);
    _hostApi = api;
    try {
      _init();
      await _managerApi.run(id, _encodeSize(params.initialSize), creationParams);
      if (identical(_hostApi, api)) _running = true;
    } catch (_) {
      if (identical(_hostApi, api)) _releaseSession();
      rethrow;
    }
  }

  @override
  Future<void> setSize(Size size) async {
    if (!isRunning()) return;
    await _hostApi?.setSize(_encodeSize(size));
  }

  pigeon.HeadlessWebViewSize _encodeSize(Size size) =>
      pigeon.HeadlessWebViewSize(width: size.width, height: size.height);

  void _onWebViewCreated() {
    if (_creationReported || _hostApi == null) return;
    _creationReported = true;
    _running = true;
    params.onWebViewCreated?.call(_controllerFromPlatform);
  }

  IOSInAppWebViewController? _releaseSession({bool transferred = false}) {
    pigeon.HeadlessWebViewFlutterApi.setUp(null, messageChannelSuffix: _channelName);
    _hostApi = null;
    _running = false;
    _creationReported = false;
    final controller = _webViewController;
    _webViewController = null;
    _controllerFromPlatform = null;
    controller?.dispose(isKeepAlive: transferred);
    if (!transferred) {
      _iosParams.pullToRefreshController?.dispose();
      _iosParams.findInteractionController?.dispose();
    }
    return controller;
  }

  void _inferInitialSettings(InAppWebViewSettings settings) {
    if (params.shouldOverrideUrlLoading != null && settings.useShouldOverrideUrlLoading == null) {
      settings.useShouldOverrideUrlLoading = true;
    }
    if (params.onLoadResource != null && settings.useOnLoadResource == null) {
      settings.useOnLoadResource = true;
    }
    if (params.onDownloadStarting != null && settings.useOnDownloadStart == null) {
      settings.useOnDownloadStart = true;
    }
    if (params.shouldInterceptAjaxRequest != null ||
        params.onAjaxProgress != null ||
        params.onAjaxReadyStateChange != null) {
      settings.useShouldInterceptAjaxRequest ??= true;
      if (params.onAjaxReadyStateChange != null && settings.useOnAjaxReadyStateChange == null) {
        settings.useOnAjaxReadyStateChange = true;
      }
      if (params.onAjaxProgress != null && settings.useOnAjaxProgress == null) {
        settings.useOnAjaxProgress = true;
      }
    }
    if (params.shouldInterceptFetchRequest != null && settings.useShouldInterceptFetchRequest == null) {
      settings.useShouldInterceptFetchRequest = true;
    }
    if (params.shouldInterceptRequest != null && settings.useShouldInterceptRequest == null) {
      settings.useShouldInterceptRequest = true;
    }
    if (params.onRenderProcessGone != null && settings.useOnRenderProcessGone == null) {
      settings.useOnRenderProcessGone = true;
    }
    if (params.onNavigationResponse != null && settings.useOnNavigationResponse == null) {
      settings.useOnNavigationResponse = true;
    }
  }

  void _init() {
    _webViewController = IOSInAppWebViewController(
      IOSInAppWebViewControllerCreationParams(id: id, webviewParams: params),
    );
    _controllerFromPlatform = params.controllerFromPlatform?.call(_webViewController!) ?? _webViewController!;
    _iosParams.pullToRefreshController?.init(id);
    _iosParams.findInteractionController?.init(id);
    pigeon.HeadlessWebViewFlutterApi.setUp(
      _HeadlessWebViewEvents(_onWebViewCreated),
      messageChannelSuffix: _channelName,
    );
  }
}

/// Object specifying creation parameters for creating a [IOSHeadlessInAppWebView].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformHeadlessInAppWebViewCreationParams] for
/// more information.
@immutable
class IOSHeadlessInAppWebViewCreationParams extends PlatformHeadlessInAppWebViewCreationParams {
  @override
  final IOSFindInteractionController? findInteractionController;

  @override
  final IOSPullToRefreshController? pullToRefreshController;

  /// Creates a new [IOSHeadlessInAppWebViewCreationParams] instance.
  const IOSHeadlessInAppWebViewCreationParams({
    super.controllerFromPlatform,
    super.initialSize,
    super.windowId,
    super.onWebViewCreated,
    super.onLoadStart,
    super.onLoadStop,
    super.onReceivedError,
    super.onReceivedHttpError,
    super.onProgressChanged,
    super.onConsoleMessage,
    super.shouldOverrideUrlLoading,
    super.onLoadResource,
    super.onScrollChanged,
    super.onDownloadStarting,
    super.onLoadResourceWithCustomScheme,
    super.onCreateWindow,
    super.onCloseWindow,
    super.onJsAlert,
    super.onJsConfirm,
    super.onJsPrompt,
    super.onReceivedHttpAuthRequest,
    super.onReceivedServerTrustAuthRequest,
    super.onReceivedClientCertRequest,
    super.shouldInterceptAjaxRequest,
    super.onAjaxReadyStateChange,
    super.onAjaxProgress,
    super.shouldInterceptFetchRequest,
    super.onUpdateVisitedHistory,
    super.onPrintRequest,
    super.onLongPressHitTestResult,
    super.onEnterFullscreen,
    super.onExitFullscreen,
    super.onPageCommitVisible,
    super.onTitleChanged,
    super.onWindowFocus,
    super.onWindowBlur,
    super.onOverScrolled,
    super.onZoomScaleChanged,
    super.onSafeBrowsingHit,
    super.onPermissionRequest,
    super.onGeolocationPermissionsShowPrompt,
    super.onGeolocationPermissionsHidePrompt,
    super.shouldInterceptRequest,
    super.onRenderProcessGone,
    super.onRenderProcessResponsive,
    super.onRenderProcessUnresponsive,
    super.onFormResubmission,
    super.onReceivedIcon,
    super.onReceivedTouchIconUrl,
    super.onJsBeforeUnload,
    super.onReceivedLoginRequest,
    super.onPermissionRequestCanceled,
    super.onRequestFocus,
    super.onWebContentProcessDidTerminate,
    super.onDidReceiveServerRedirectForProvisionalNavigation,
    super.onNavigationResponse,
    super.shouldAllowDeprecatedTLS,
    super.onCameraCaptureStateChanged,
    super.onMicrophoneCaptureStateChanged,
    super.onContentSizeChanged,
    super.initialUrlRequest,
    super.initialFile,
    super.initialData,
    super.initialSettings,
    super.contextMenu,
    super.initialUserScripts,
    this.pullToRefreshController,
    this.findInteractionController,
  });

  /// Creates a [IOSHeadlessInAppWebViewCreationParams] instance based on [PlatformHeadlessInAppWebViewCreationParams].
  IOSHeadlessInAppWebViewCreationParams.fromPlatformHeadlessInAppWebViewCreationParams(
    PlatformHeadlessInAppWebViewCreationParams params,
  ) : this(
        controllerFromPlatform: params.controllerFromPlatform,
        initialSize: params.initialSize,
        windowId: params.windowId,
        onWebViewCreated: params.onWebViewCreated,
        onLoadStart: params.onLoadStart,
        onLoadStop: params.onLoadStop,
        onReceivedError: params.onReceivedError,
        onReceivedHttpError: params.onReceivedHttpError,
        onProgressChanged: params.onProgressChanged,
        onConsoleMessage: params.onConsoleMessage,
        shouldOverrideUrlLoading: params.shouldOverrideUrlLoading,
        onLoadResource: params.onLoadResource,
        onScrollChanged: params.onScrollChanged,
        onDownloadStarting: params.onDownloadStarting,
        onLoadResourceWithCustomScheme: params.onLoadResourceWithCustomScheme,
        onCreateWindow: params.onCreateWindow,
        onCloseWindow: params.onCloseWindow,
        onJsAlert: params.onJsAlert,
        onJsConfirm: params.onJsConfirm,
        onJsPrompt: params.onJsPrompt,
        onReceivedHttpAuthRequest: params.onReceivedHttpAuthRequest,
        onReceivedServerTrustAuthRequest: params.onReceivedServerTrustAuthRequest,
        onReceivedClientCertRequest: params.onReceivedClientCertRequest,
        shouldInterceptAjaxRequest: params.shouldInterceptAjaxRequest,
        onAjaxReadyStateChange: params.onAjaxReadyStateChange,
        onAjaxProgress: params.onAjaxProgress,
        shouldInterceptFetchRequest: params.shouldInterceptFetchRequest,
        onUpdateVisitedHistory: params.onUpdateVisitedHistory,
        onPrintRequest: params.onPrintRequest,
        onLongPressHitTestResult: params.onLongPressHitTestResult,
        onEnterFullscreen: params.onEnterFullscreen,
        onExitFullscreen: params.onExitFullscreen,
        onPageCommitVisible: params.onPageCommitVisible,
        onTitleChanged: params.onTitleChanged,
        onWindowFocus: params.onWindowFocus,
        onWindowBlur: params.onWindowBlur,
        onOverScrolled: params.onOverScrolled,
        onZoomScaleChanged: params.onZoomScaleChanged,
        onSafeBrowsingHit: params.onSafeBrowsingHit,
        onPermissionRequest: params.onPermissionRequest,
        onGeolocationPermissionsShowPrompt: params.onGeolocationPermissionsShowPrompt,
        onGeolocationPermissionsHidePrompt: params.onGeolocationPermissionsHidePrompt,
        shouldInterceptRequest: params.shouldInterceptRequest,
        onRenderProcessGone: params.onRenderProcessGone,
        onRenderProcessResponsive: params.onRenderProcessResponsive,
        onRenderProcessUnresponsive: params.onRenderProcessUnresponsive,
        onFormResubmission: params.onFormResubmission,
        onReceivedIcon: params.onReceivedIcon,
        onReceivedTouchIconUrl: params.onReceivedTouchIconUrl,
        onJsBeforeUnload: params.onJsBeforeUnload,
        onReceivedLoginRequest: params.onReceivedLoginRequest,
        onPermissionRequestCanceled: params.onPermissionRequestCanceled,
        onRequestFocus: params.onRequestFocus,
        onWebContentProcessDidTerminate: params.onWebContentProcessDidTerminate,
        onDidReceiveServerRedirectForProvisionalNavigation:
            params.onDidReceiveServerRedirectForProvisionalNavigation,
        onNavigationResponse: params.onNavigationResponse,
        shouldAllowDeprecatedTLS: params.shouldAllowDeprecatedTLS,
        onCameraCaptureStateChanged: params.onCameraCaptureStateChanged,
        onMicrophoneCaptureStateChanged: params.onMicrophoneCaptureStateChanged,
        onContentSizeChanged: params.onContentSizeChanged,
        initialUrlRequest: params.initialUrlRequest,
        initialFile: params.initialFile,
        initialData: params.initialData,
        initialSettings: params.initialSettings,
        contextMenu: params.contextMenu,
        initialUserScripts: params.initialUserScripts,
        pullToRefreshController: params.pullToRefreshController as IOSPullToRefreshController?,
        findInteractionController: params.findInteractionController as IOSFindInteractionController?,
      );
}

class _HeadlessWebViewEvents implements pigeon.HeadlessWebViewFlutterApi {
  _HeadlessWebViewEvents(this._onWebViewCreated);

  final VoidCallback _onWebViewCreated;

  @override
  Future<void> onWebViewCreated() async => _onWebViewCreated();
}

extension InternalHeadlessInAppWebView on IOSHeadlessInAppWebView {
  IOSInAppWebViewController? takeControllerForWidget(String adoptedId) {
    if (!_running || id != adoptedId) return null;
    _wasTransferred = true;
    return _releaseSession(transferred: true);
  }
}
