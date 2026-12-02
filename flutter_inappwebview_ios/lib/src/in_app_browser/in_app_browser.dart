import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_ios/src/find_interaction/find_interaction_controller.dart';
import 'package:flutter_inappwebview_ios/src/in_app_webview/in_app_webview_controller.dart';
import 'package:flutter_inappwebview_ios/src/in_app_webview/navigation_codec.dart';
import 'package:flutter_inappwebview_ios/src/pull_to_refresh/pull_to_refresh_controller.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

/// Object specifying creation parameters for creating a [IOSInAppBrowser].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformInAppBrowserCreationParams] for
/// more information.
class IOSInAppBrowserCreationParams extends PlatformInAppBrowserCreationParams {
  /// Creates a new [IOSInAppBrowserCreationParams] instance.
  const IOSInAppBrowserCreationParams({
    super.contextMenu,
    this.pullToRefreshController,
    this.findInteractionController,
    super.initialUserScripts,
    super.windowId,
  });

  /// Creates a [IOSInAppBrowserCreationParams] instance based on [PlatformInAppBrowserCreationParams].
  factory IOSInAppBrowserCreationParams.fromPlatformInAppBrowserCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformInAppBrowserCreationParams params,
  ) {
    return IOSInAppBrowserCreationParams(
      contextMenu: params.contextMenu,
      pullToRefreshController: params.pullToRefreshController as IOSPullToRefreshController?,
      findInteractionController: params.findInteractionController as IOSFindInteractionController?,
      initialUserScripts: params.initialUserScripts,
      windowId: params.windowId,
    );
  }

  @override
  final IOSFindInteractionController? findInteractionController;

  @override
  final IOSPullToRefreshController? pullToRefreshController;
}

///{@macro flutter_inappwebview_platform_interface.PlatformInAppBrowser}
class IOSInAppBrowser extends PlatformInAppBrowser {
  @override
  final String id = IdGenerator.generate();

  /// Constructs a [IOSInAppBrowser].
  IOSInAppBrowser(PlatformInAppBrowserCreationParams params)
    : super.implementation(
        params is IOSInAppBrowserCreationParams
            ? params
            : IOSInAppBrowserCreationParams.fromPlatformInAppBrowserCreationParams(params),
      ) {
    _contextMenu = params.contextMenu;
  }

  static final IOSInAppBrowser _staticValue = IOSInAppBrowser(const IOSInAppBrowserCreationParams());

  /// Provide static access.
  factory IOSInAppBrowser.static() {
    return _staticValue;
  }

  IOSInAppBrowserCreationParams get _iosParams => params as IOSInAppBrowserCreationParams;

  static final _managerApi = pigeon.InAppBrowserManagerHostApi();

  String get _channelName => 'com.pichillilorenzo/flutter_inappbrowser_$id';

  pigeon.InAppBrowserHostApi? _browserApi;
  Completer<void>? _closed;

  ContextMenu? _contextMenu;

  @override
  ContextMenu? get contextMenu => _contextMenu;

  final Map<int, InAppBrowserMenuItem> _menuItems = HashMap();
  bool _isOpened = false;
  IOSInAppWebViewController? _webViewController;

  @override
  IOSInAppWebViewController? get webViewController {
    return _isOpened ? _webViewController : null;
  }

  void _init() {
    _closed = Completer<void>();
    _browserApi = pigeon.InAppBrowserHostApi(messageChannelSuffix: _channelName);
    pigeon.InAppBrowserFlutterApi.setUp(_InAppBrowserEvents(this), messageChannelSuffix: _channelName);

    _webViewController = IOSInAppWebViewController.fromInAppBrowser(
      IOSInAppWebViewControllerCreationParams(id: id),
      _channelName,
      this,
      initialUserScripts,
    );
    _iosParams.pullToRefreshController?.init(id);
    _iosParams.findInteractionController?.init(id);
  }

  void _debugLog(String method, Map<String, Object?> args) {
    debugLog(
      className: runtimeType.toString(),
      id: id,
      debugLoggingSettings: PlatformInAppBrowser.debugLoggingSettings,
      method: method,
      args: args,
    );
  }

  void _onBrowserCreated() {
    _debugLog('onBrowserCreated', const {});
    eventHandler?.onBrowserCreated();
  }

  void _onMenuItemClicked(int id) {
    _debugLog('onMenuItemClicked', {'id': id});
    _menuItems[id]?.onClick?.call();
  }

  void _onExit() {
    _debugLog('onExit', const {});
    _disposeSession();
    eventHandler?.onExit();
  }

  Future<void> _open(pigeon.InAppBrowserSource source, InAppBrowserClassSettings? settings) async {
    if (_isOpened) throw StateError('The browser is already opened.');
    final request = pigeon.InAppBrowserOpenRequest(
      id: id,
      windowId: windowId,
      source: source,
      settings: (settings ?? InAppBrowserClassSettings()).toMap(),
      contextMenu: contextMenu?.toMap() ?? {},
      initialUserScripts: [for (final script in initialUserScripts ?? const <UserScript>[]) script.toMap()],
      pullToRefreshSettings: (pullToRefreshController?.settings ?? PullToRefreshSettings(enabled: false))
          .toMap(),
      menuItems: [for (final item in _menuItems.values) item.toMap()],
    );
    _isOpened = true;
    try {
      _init();
      await _managerApi.open(request);
    } catch (_) {
      _disposeSession();
      rethrow;
    }
  }

  @override
  Future<void> openUrlRequest({
    required URLRequest urlRequest,
    // ignore: deprecated_member_use_from_same_package
    InAppBrowserClassSettings? settings,
  }) async {
    assert(urlRequest.url != null && urlRequest.url.toString().isNotEmpty);

    await _open(pigeon.InAppBrowserUrlSource(request: encodeNavigationRequest(urlRequest)), settings);
  }

  @override
  Future<void> openFile({
    required String assetFilePath,
    // ignore: deprecated_member_use_from_same_package
    InAppBrowserClassSettings? settings,
  }) async {
    assert(assetFilePath.isNotEmpty);

    await _open(pigeon.InAppBrowserFileSource(assetFilePath: assetFilePath), settings);
  }

  @override
  Future<void> openData({
    required String data,
    String mimeType = "text/html",
    String encoding = "utf8",
    WebUri? baseUrl,
    WebUri? historyUrl,
    // ignore: deprecated_member_use_from_same_package
    InAppBrowserClassSettings? settings,
  }) async {
    await _open(
      pigeon.InAppBrowserDataSource(
        data: data,
        mimeType: mimeType,
        encoding: encoding,
        baseUrl: baseUrl?.toString() ?? 'about:blank',
      ),
      settings,
    );
  }

  @override
  Future<void> openWithSystemBrowser({required WebUri url}) {
    assert(url.toString().isNotEmpty);
    return _managerApi.openWithSystemBrowser(url.toString());
  }

  @override
  void addMenuItem(InAppBrowserMenuItem menuItem) {
    _menuItems[menuItem.id] = menuItem;
  }

  @override
  void addMenuItems(List<InAppBrowserMenuItem> menuItems) {
    for (final menuItem in menuItems) {
      _menuItems[menuItem.id] = menuItem;
    }
  }

  @override
  bool removeMenuItem(InAppBrowserMenuItem menuItem) {
    return _menuItems.remove(menuItem.id) != null;
  }

  @override
  void removeMenuItems(List<InAppBrowserMenuItem> menuItems) {
    for (final menuItem in menuItems) {
      removeMenuItem(menuItem);
    }
  }

  @override
  void removeAllMenuItem() {
    _menuItems.clear();
  }

  @override
  bool hasMenuItem(InAppBrowserMenuItem menuItem) {
    return _menuItems.containsKey(menuItem.id);
  }

  @override
  Future<void> show() async {
    assert(_isOpened, 'The browser is not opened.');

    await _browserApi?.show();
  }

  @override
  Future<void> hide() async {
    assert(_isOpened, 'The browser is not opened.');

    await _browserApi?.hide();
  }

  @override
  Future<void> close() async {
    assert(_isOpened, 'The browser is not opened.');

    final closed = _closed;
    await _browserApi?.close();
    await closed?.future;
  }

  @override
  Future<bool> isHidden() async {
    assert(_isOpened, 'The browser is not opened.');

    return await _browserApi?.isHidden() ?? false;
  }

  @override
  Future<void> setSettings({required InAppBrowserClassSettings settings}) async {
    assert(_isOpened, 'The browser is not opened.');

    await _webViewController?.setSettingsMap(settings.toMap());
  }

  @override
  Future<InAppBrowserClassSettings?> getSettings() async {
    assert(_isOpened, 'The browser is not opened.');

    final settings = await _webViewController?.getSettingsMap();
    return settings == null ? null : InAppBrowserClassSettings.fromMap(settings);
  }

  @override
  bool isOpened() {
    return _isOpened;
  }

  @override
  @mustCallSuper
  void dispose() {
    super.dispose();
    _disposeSession();
  }

  void _disposeSession() {
    final closed = _closed;
    _closed = null;
    _isOpened = false;
    if (closed == null) return;

    _browserApi = null;
    pigeon.InAppBrowserFlutterApi.setUp(null, messageChannelSuffix: _channelName);
    _webViewController?.dispose();
    _webViewController = null;
    pullToRefreshController?.dispose();
    findInteractionController?.dispose();
    closed.complete();
  }
}

class _InAppBrowserEvents implements pigeon.InAppBrowserFlutterApi {
  _InAppBrowserEvents(this.browser);

  final IOSInAppBrowser browser;

  @override
  Future<void> onBrowserCreated() async => browser._onBrowserCreated();

  @override
  Future<void> onMenuItemClicked(int id) async => browser._onMenuItemClicked(id);

  @override
  Future<void> onExit() async => browser._onExit();
}

extension InternalInAppBrowser on IOSInAppBrowser {
  void setContextMenu(ContextMenu? contextMenu) {
    _contextMenu = contextMenu;
  }
}
