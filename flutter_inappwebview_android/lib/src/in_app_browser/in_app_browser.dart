import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import '../pigeon/android_pigeon_channel.dart';
import '../pigeon/in_app_browser_api.g.dart' as pigeon;
import '../find_interaction/find_interaction_controller.dart';
import '../in_app_webview/in_app_webview_controller.dart';
import '../pull_to_refresh/pull_to_refresh_controller.dart';

/// Object specifying creation parameters for creating a [AndroidInAppBrowser].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformInAppBrowserCreationParams] for
/// more information.
class AndroidInAppBrowserCreationParams
    extends PlatformInAppBrowserCreationParams {
  /// Creates a new [AndroidInAppBrowserCreationParams] instance.
  const AndroidInAppBrowserCreationParams({
    super.contextMenu,
    this.pullToRefreshController,
    this.findInteractionController,
    super.initialUserScripts,
    super.windowId,
  });

  /// Creates a [AndroidInAppBrowserCreationParams] instance based on [PlatformInAppBrowserCreationParams].
  factory AndroidInAppBrowserCreationParams.fromPlatformInAppBrowserCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformInAppBrowserCreationParams params,
  ) {
    return AndroidInAppBrowserCreationParams(
      contextMenu: params.contextMenu,
      pullToRefreshController:
          params.pullToRefreshController as AndroidPullToRefreshController?,
      findInteractionController:
          params.findInteractionController as AndroidFindInteractionController?,
      initialUserScripts: params.initialUserScripts,
      windowId: params.windowId,
    );
  }

  @override
  final AndroidFindInteractionController? findInteractionController;

  @override
  final AndroidPullToRefreshController? pullToRefreshController;
}

///{@macro flutter_inappwebview_platform_interface.PlatformInAppBrowser}
class AndroidInAppBrowser extends PlatformInAppBrowser with ChannelController {
  @override
  final String id = IdGenerator.generate();

  /// Constructs a [AndroidInAppBrowser].
  AndroidInAppBrowser(PlatformInAppBrowserCreationParams params)
    : super.implementation(
        params is AndroidInAppBrowserCreationParams
            ? params
            : AndroidInAppBrowserCreationParams.fromPlatformInAppBrowserCreationParams(
                params,
              ),
      ) {
    _contextMenu = params.contextMenu;
  }

  static final AndroidInAppBrowser _staticValue = AndroidInAppBrowser(
    AndroidInAppBrowserCreationParams(),
  );

  /// Provide static access.
  factory AndroidInAppBrowser.static() {
    return _staticValue;
  }

  AndroidInAppBrowserCreationParams get _androidParams =>
      params as AndroidInAppBrowserCreationParams;

  static final pigeon.InAppBrowserManagerHostApi _managerApi =
      pigeon.InAppBrowserManagerHostApi();

  /// Typed channel to the native browser (`messageChannelSuffix` = [id]);
  /// null until the browser is opened and after [dispose], when every call
  /// is a no-op like the old closed channel.
  pigeon.InAppBrowserHostApi? _hostApi;

  ContextMenu? _contextMenu;

  @override
  ContextMenu? get contextMenu => _contextMenu;

  final Map<int, InAppBrowserMenuItem> _menuItems = HashMap();
  bool _isOpened = false;
  AndroidInAppWebViewController? _webViewController;

  @override
  AndroidInAppWebViewController? get webViewController {
    return _isOpened ? _webViewController : null;
  }

  void _init() {
    // The FlutterApi handler must exist before `open`, or onBrowserCreated
    // would be lost.
    _hostApi = pigeon.InAppBrowserHostApi(messageChannelSuffix: id);
    pigeon.InAppBrowserFlutterApi.setUp(
      _InAppBrowserEvents(this),
      messageChannelSuffix: id,
    );

    // The embedded WebView keeps talking on the adapter channel.
    channel = AndroidPigeonChannel(
      'com.pichillilorenzo/flutter_inappbrowser_$id',
    );
    handler = _handleMethod;
    initMethodCallHandler();

    _webViewController = AndroidInAppWebViewController.fromInAppBrowser(
      AndroidInAppWebViewControllerCreationParams(id: id),
      channel!,
      this,
      initialUserScripts,
    );
    _androidParams.pullToRefreshController?.init(id);
    _androidParams.findInteractionController?.init(id);
  }

  void _debugLog(String method, dynamic args) {
    debugLog(
      className: runtimeType.toString(),
      id: id,
      debugLoggingSettings: PlatformInAppBrowser.debugLoggingSettings,
      method: method,
      args: args,
    );
  }

  Future<dynamic> _handleMethod(MethodCall call) async {
    return _webViewController?.handleMethod(call);
  }

  void _onBrowserCreated() {
    _debugLog('onBrowserCreated', const <String, dynamic>{});
    eventHandler?.onBrowserCreated();
  }

  void _onMenuItemClicked(int id) {
    _debugLog('onMenuItemClicked', <String, dynamic>{'id': id});
    _menuItems[id]?.onClick?.call();
  }

  void _onExit() {
    _debugLog('onExit', const <String, dynamic>{});
    _isOpened = false;
    final onExit = eventHandler?.onExit;
    dispose();
    onExit?.call();
  }

  Map<String, dynamic> _prepareOpenRequest({
    InAppBrowserClassSettings? settings,
  }) {
    assert(!_isOpened, 'The browser is already opened.');
    _isOpened = true;
    _init();

    var initialSettings =
        settings?.toMap() ?? InAppBrowserClassSettings().toMap();

    Map<String, dynamic> pullToRefreshSettings =
        pullToRefreshController?.settings.toMap() ??
        PullToRefreshSettings(enabled: false).toMap();

    List<Map<String, dynamic>> menuItemList = [];
    _menuItems.forEach((key, value) {
      menuItemList.add(value.toMap());
    });

    Map<String, dynamic> args = <String, dynamic>{};
    args.putIfAbsent('settings', () => initialSettings);
    args.putIfAbsent('contextMenu', () => contextMenu?.toMap() ?? {});
    args.putIfAbsent('windowId', () => windowId);
    args.putIfAbsent(
      'initialUserScripts',
      () => initialUserScripts?.map((e) => e.toMap()).toList() ?? [],
    );
    args.putIfAbsent('pullToRefreshSettings', () => pullToRefreshSettings);
    args.putIfAbsent('menuItems', () => menuItemList);
    return args;
  }

  @override
  Future<void> openUrlRequest({
    required URLRequest urlRequest,
    // ignore: deprecated_member_use_from_same_package
    InAppBrowserClassSettings? settings,
  }) async {
    assert(urlRequest.url != null && urlRequest.url.toString().isNotEmpty);

    Map<String, dynamic> args = _prepareOpenRequest(settings: settings);
    args.putIfAbsent('urlRequest', () => urlRequest.toMap());
    await _managerApi.open(id, args);
  }

  @override
  Future<void> openFile({
    required String assetFilePath,
    // ignore: deprecated_member_use_from_same_package
    InAppBrowserClassSettings? settings,
  }) async {
    assert(assetFilePath.isNotEmpty);

    Map<String, dynamic> args = _prepareOpenRequest(settings: settings);
    args.putIfAbsent('assetFilePath', () => assetFilePath);
    await _managerApi.open(id, args);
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
    Map<String, dynamic> args = _prepareOpenRequest(settings: settings);
    args.putIfAbsent('data', () => data);
    args.putIfAbsent('mimeType', () => mimeType);
    args.putIfAbsent('encoding', () => encoding);
    args.putIfAbsent('baseUrl', () => baseUrl?.toString() ?? "about:blank");
    args.putIfAbsent(
      'historyUrl',
      () => historyUrl?.toString() ?? "about:blank",
    );
    await _managerApi.open(id, args);
  }

  @override
  Future<void> openWithSystemBrowser({required WebUri url}) async {
    assert(url.toString().isNotEmpty);

    await _managerApi.openWithSystemBrowser(url.toString());
  }

  @override
  void addMenuItem(InAppBrowserMenuItem menuItem) {
    _menuItems[menuItem.id] = menuItem;
  }

  @override
  void addMenuItems(List<InAppBrowserMenuItem> menuItems) {
    for (var menuItem in menuItems) {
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

    await _hostApi?.show();
  }

  @override
  Future<void> hide() async {
    assert(_isOpened, 'The browser is not opened.');

    await _hostApi?.hide();
  }

  @override
  Future<void> close() async {
    assert(_isOpened, 'The browser is not opened.');

    await _hostApi?.close();
  }

  @override
  Future<bool> isHidden() async {
    assert(_isOpened, 'The browser is not opened.');

    return await _hostApi?.isHidden() ?? false;
  }

  @override
  Future<void> setSettings({
    required InAppBrowserClassSettings settings,
  }) async {
    assert(_isOpened, 'The browser is not opened.');

    await _hostApi?.setSettings(settings.toMap());
  }

  @override
  Future<InAppBrowserClassSettings?> getSettings() async {
    assert(_isOpened, 'The browser is not opened.');

    Map<dynamic, dynamic>? settings = await _hostApi?.getSettings();
    if (settings != null) {
      settings = settings.cast<String, dynamic>();
      return InAppBrowserClassSettings.fromMap(
        settings as Map<String, dynamic>,
      );
    }

    return null;
  }

  @override
  bool isOpened() {
    return _isOpened;
  }

  @override
  @mustCallSuper
  void dispose() {
    super.dispose();
    if (_hostApi != null) {
      pigeon.InAppBrowserFlutterApi.setUp(null, messageChannelSuffix: id);
      _hostApi = null;
    }
    disposeChannel();
    _webViewController?.dispose();
    _webViewController = null;
    pullToRefreshController?.dispose();
    findInteractionController?.dispose();
  }
}

/// Receives the typed `InAppBrowserFlutterApi` events of one browser.
class _InAppBrowserEvents implements pigeon.InAppBrowserFlutterApi {
  _InAppBrowserEvents(this._browser);

  final AndroidInAppBrowser _browser;

  @override
  void onBrowserCreated() => _browser._onBrowserCreated();

  @override
  void onExit() => _browser._onExit();

  @override
  void onMenuItemClicked(int id) => _browser._onMenuItemClicked(id);
}

extension InternalInAppBrowser on AndroidInAppBrowser {
  void setContextMenu(ContextMenu? contextMenu) {
    _contextMenu = contextMenu;
  }
}
