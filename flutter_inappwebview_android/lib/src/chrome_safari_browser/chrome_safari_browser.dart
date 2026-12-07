// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import '../pigeon/chrome_safari_browser_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidChromeSafariBrowser].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformChromeSafariBrowserCreationParams] for
/// more information.
@immutable
class AndroidChromeSafariBrowserCreationParams
    extends PlatformChromeSafariBrowserCreationParams {
  /// Creates a new [AndroidChromeSafariBrowserCreationParams] instance.
  const AndroidChromeSafariBrowserCreationParams();

  /// Creates a [AndroidChromeSafariBrowserCreationParams] instance based on [PlatformChromeSafariBrowserCreationParams].
  factory AndroidChromeSafariBrowserCreationParams.fromPlatformChromeSafariBrowserCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformChromeSafariBrowserCreationParams params,
  ) {
    return AndroidChromeSafariBrowserCreationParams();
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformChromeSafariBrowser}
class AndroidChromeSafariBrowser extends PlatformChromeSafariBrowser {
  @override
  final String id = IdGenerator.generate();

  /// Constructs a [AndroidChromeSafariBrowser].
  AndroidChromeSafariBrowser(PlatformChromeSafariBrowserCreationParams params)
    : super.implementation(
        params is AndroidChromeSafariBrowserCreationParams
            ? params
            : AndroidChromeSafariBrowserCreationParams.fromPlatformChromeSafariBrowserCreationParams(
                params,
              ),
      );

  static final AndroidChromeSafariBrowser _staticValue =
      AndroidChromeSafariBrowser(AndroidChromeSafariBrowserCreationParams());

  /// Provide static access.
  factory AndroidChromeSafariBrowser.static() {
    return _staticValue;
  }

  ChromeSafariBrowserActionButton? _actionButton;
  final Map<int, ChromeSafariBrowserMenuItem> _menuItems = HashMap();
  ChromeSafariBrowserSecondaryToolbar? _secondaryToolbar;
  bool _isOpened = false;

  static final pigeon.ChromeSafariBrowserManagerHostApi _managerApi =
      pigeon.ChromeSafariBrowserManagerHostApi();

  /// Typed channel to the native browser (`messageChannelSuffix` = [id]);
  /// null until the browser is opened and after [dispose], when every call
  /// is a no-op like the old closed channel.
  pigeon.ChromeSafariBrowserHostApi? _hostApi;

  void _init() {
    // The FlutterApi handler must exist before `open`, or the first events
    // would be lost.
    _hostApi = pigeon.ChromeSafariBrowserHostApi(messageChannelSuffix: id);
    pigeon.ChromeSafariBrowserFlutterApi.setUp(
      _ChromeSafariBrowserEvents(this),
      messageChannelSuffix: id,
    );
  }

  void _debugLog(String method, dynamic args) {
    debugLog(
      className: runtimeType.toString(),
      id: id,
      debugLoggingSettings: PlatformChromeSafariBrowser.debugLoggingSettings,
      method: method,
      args: args,
    );
  }

  void _onServiceConnected() {
    _debugLog('onServiceConnected', const <String, dynamic>{});
    eventHandler?.onServiceConnected();
  }

  void _onOpened() {
    _debugLog('onOpened', const <String, dynamic>{});
    eventHandler?.onOpened();
  }

  void _onCompletedInitialLoad() {
    _debugLog('onCompletedInitialLoad', const <String, dynamic>{});
    // Android never reports whether the initial load succeeded.
    eventHandler?.onCompletedInitialLoad(null);
  }

  void _onNavigationEvent(int navigationEvent) {
    _debugLog('onNavigationEvent', <String, dynamic>{
      'navigationEvent': navigationEvent,
    });
    eventHandler?.onNavigationEvent(
      CustomTabsNavigationEventType.fromNativeValue(navigationEvent),
    );
  }

  void _onRelationshipValidationResult(
    int relation,
    String requestedOrigin,
    bool result,
  ) {
    _debugLog('onRelationshipValidationResult', <String, dynamic>{
      'relation': relation,
      'requestedOrigin': requestedOrigin,
      'result': result,
    });
    eventHandler?.onRelationshipValidationResult(
      CustomTabsRelationType.fromNativeValue(relation),
      WebUri(requestedOrigin),
      result,
    );
  }

  void _onClosed() {
    _debugLog('onClosed', const <String, dynamic>{});
    _isOpened = false;
    final onClosed = eventHandler?.onClosed;
    dispose();
    onClosed?.call();
  }

  void _onItemActionPerform(int id, String url, String? title) {
    _debugLog('onItemActionPerform', <String, dynamic>{
      'id': id,
      'url': url,
      'title': title,
    });
    final actionTitle = title ?? '';
    if (_actionButton?.id == id) {
      if (_actionButton?.action != null) {
        _actionButton?.action!(url, actionTitle);
      }
      if (_actionButton?.onClick != null) {
        _actionButton?.onClick!(WebUri(url), actionTitle);
      }
    } else if (_menuItems[id] != null) {
      if (_menuItems[id]?.onClick != null) {
        _menuItems[id]?.onClick!(WebUri(url), actionTitle);
      }
    }
  }

  void _onSecondaryItemActionPerform(String name, String? urlString) {
    _debugLog('onSecondaryItemActionPerform', <String, dynamic>{
      'name': name,
      'url': urlString,
    });
    final clickableIDs = _secondaryToolbar?.clickableIDs;
    if (clickableIDs != null) {
      WebUri? url = urlString != null ? WebUri(urlString) : null;
      for (final clickable in clickableIDs) {
        var clickableFullname = clickable.id.name;
        if (clickable.id.defType != null && !clickableFullname.contains("/")) {
          clickableFullname = "${clickable.id.defType}/$clickableFullname";
        }
        if (clickable.id.defPackage != null &&
            !clickableFullname.contains(":")) {
          clickableFullname = "${clickable.id.defPackage}:$clickableFullname";
        }
        if (clickableFullname == name) {
          if (clickable.onClick != null) {
            clickable.onClick!(url);
          }
          break;
        }
      }
    }
  }

  void _onMessageChannelReady() {
    _debugLog('onMessageChannelReady', const <String, dynamic>{});
    eventHandler?.onMessageChannelReady();
  }

  void _onPostMessage(String message) {
    _debugLog('onPostMessage', <String, dynamic>{'message': message});
    eventHandler?.onPostMessage(message);
  }

  void _onVerticalScrollEvent(bool isDirectionUp) {
    _debugLog('onVerticalScrollEvent', <String, dynamic>{
      'isDirectionUp': isDirectionUp,
    });
    eventHandler?.onVerticalScrollEvent(isDirectionUp);
  }

  void _onGreatestScrollPercentageIncreased(int scrollPercentage) {
    _debugLog('onGreatestScrollPercentageIncreased', <String, dynamic>{
      'scrollPercentage': scrollPercentage,
    });
    eventHandler?.onGreatestScrollPercentageIncreased(scrollPercentage);
  }

  void _onSessionEnded(bool didUserInteract) {
    _debugLog('onSessionEnded', <String, dynamic>{
      'didUserInteract': didUserInteract,
    });
    eventHandler?.onSessionEnded(didUserInteract);
  }

  @override
  Future<void> open({
    WebUri? url,
    Map<String, String>? headers,
    List<WebUri>? otherLikelyURLs,
    WebUri? referrer,
    ChromeSafariBrowserSettings? settings,
  }) async {
    assert(!_isOpened, 'The browser is already opened.');
    _isOpened = true;

    if (Util.isIOS) {
      assert(url != null, 'The specified URL must not be null on iOS.');
      assert(
        ['http', 'https'].contains(url!.scheme),
        'The specified URL has an unsupported scheme. Only HTTP and HTTPS URLs are supported on iOS.',
      );
    }
    if (url != null) {
      assert(url.toString().isNotEmpty, 'The specified URL must not be empty.');
    }

    _init();

    final menuItemList = <pigeon.AndroidChromeMenuItem>[
      for (final menuItem in _menuItems.values)
        pigeon.AndroidChromeMenuItem(id: menuItem.id, label: menuItem.label),
    ];

    var initialSettings =
        settings?.toMap() ?? ChromeSafariBrowserSettings().toMap();

    final actionButton = _actionButton;
    final secondaryToolbar = _secondaryToolbar;
    await _managerApi.open(
      id,
      url?.toString(),
      headers,
      otherLikelyURLs?.map((e) => e.toString()).toList(),
      referrer?.toString(),
      initialSettings,
      actionButton == null
          ? null
          : pigeon.AndroidChromeActionButton(
              id: actionButton.id,
              icon: actionButton.icon,
              description: actionButton.description,
              shouldTint: actionButton.shouldTint,
            ),
      secondaryToolbar == null
          ? null
          : _secondaryToolbarToApi(secondaryToolbar),
      menuItemList,
    );
  }

  @override
  Future<void> launchUrl({
    required WebUri url,
    Map<String, String>? headers,
    List<WebUri>? otherLikelyURLs,
    WebUri? referrer,
  }) async {
    await _hostApi?.launchUrl(
      url.toString(),
      headers,
      referrer?.toString(),
      otherLikelyURLs?.map((e) => e.toString()).toList(),
    );
  }

  @override
  Future<bool> mayLaunchUrl({
    WebUri? url,
    List<WebUri>? otherLikelyURLs,
  }) async {
    return await _hostApi?.mayLaunchUrl(
          url?.toString(),
          otherLikelyURLs?.map((e) => e.toString()).toList(),
        ) ??
        false;
  }

  @override
  Future<bool> validateRelationship({
    required CustomTabsRelationType relation,
    required WebUri origin,
  }) async {
    return await _hostApi?.validateRelationship(
          relation.toNativeValue()!,
          origin.toString(),
        ) ??
        false;
  }

  @override
  Future<void> close() async {
    await _hostApi?.close();
  }

  @override
  void setActionButton(ChromeSafariBrowserActionButton actionButton) {
    _actionButton = actionButton;
  }

  @override
  Future<void> updateActionButton({
    required Uint8List icon,
    required String description,
  }) async {
    await _hostApi?.updateActionButton(icon, description);
    _actionButton?.icon = icon;
    _actionButton?.description = description;
  }

  @override
  void setSecondaryToolbar(
    ChromeSafariBrowserSecondaryToolbar secondaryToolbar,
  ) {
    _secondaryToolbar = secondaryToolbar;
  }

  @override
  Future<void> updateSecondaryToolbar(
    ChromeSafariBrowserSecondaryToolbar secondaryToolbar,
  ) async {
    await _hostApi?.updateSecondaryToolbar(
      _secondaryToolbarToApi(secondaryToolbar),
    );
    _secondaryToolbar = secondaryToolbar;
  }

  @override
  void addMenuItem(ChromeSafariBrowserMenuItem menuItem) {
    _menuItems[menuItem.id] = menuItem;
  }

  @override
  void addMenuItems(List<ChromeSafariBrowserMenuItem> menuItems) {
    for (var menuItem in menuItems) {
      _menuItems[menuItem.id] = menuItem;
    }
  }

  @override
  Future<bool> requestPostMessageChannel({
    required WebUri sourceOrigin,
    WebUri? targetOrigin,
  }) async {
    return await _hostApi?.requestPostMessageChannel(
          sourceOrigin.toString(),
          targetOrigin?.toString(),
        ) ??
        false;
  }

  @override
  Future<CustomTabsPostMessageResultType> postMessage(String message) async {
    return CustomTabsPostMessageResultType.fromNativeValue(
          await _hostApi?.postMessage(message),
        ) ??
        CustomTabsPostMessageResultType.FAILURE_MESSAGING_ERROR;
  }

  @override
  Future<bool> isEngagementSignalsApiAvailable() async {
    return await _hostApi?.isEngagementSignalsApiAvailable() ?? false;
  }

  @override
  Future<bool> isAvailable() async {
    return await _managerApi.isAvailable();
  }

  @override
  Future<int> getMaxToolbarItems() async {
    return await _managerApi.getMaxToolbarItems();
  }

  @override
  Future<String?> getPackageName({
    List<String>? packages,
    bool ignoreDefault = false,
  }) async {
    return await _managerApi.getPackageName(packages, ignoreDefault);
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
      pigeon.ChromeSafariBrowserFlutterApi.setUp(
        null,
        messageChannelSuffix: id,
      );
      _hostApi = null;
    }
  }
}

pigeon.AndroidChromeResource _resourceToApi(AndroidResource resource) {
  return pigeon.AndroidChromeResource(
    name: resource.name,
    defType: resource.defType,
    defPackage: resource.defPackage,
  );
}

pigeon.AndroidChromeSecondaryToolbar _secondaryToolbarToApi(
  ChromeSafariBrowserSecondaryToolbar secondaryToolbar,
) {
  return pigeon.AndroidChromeSecondaryToolbar(
    layout: _resourceToApi(secondaryToolbar.layout),
    clickableIDs: [
      for (final clickable in secondaryToolbar.clickableIDs)
        _resourceToApi(clickable.id),
    ],
  );
}

class _ChromeSafariBrowserEvents
    implements pigeon.ChromeSafariBrowserFlutterApi {
  _ChromeSafariBrowserEvents(this._browser);

  final AndroidChromeSafariBrowser _browser;

  @override
  void onServiceConnected() => _browser._onServiceConnected();

  @override
  void onOpened() => _browser._onOpened();

  @override
  void onCompletedInitialLoad() => _browser._onCompletedInitialLoad();

  @override
  void onNavigationEvent(int navigationEvent) =>
      _browser._onNavigationEvent(navigationEvent);

  @override
  void onClosed() => _browser._onClosed();

  @override
  void onItemActionPerform(int id, String url, String? title) =>
      _browser._onItemActionPerform(id, url, title);

  @override
  void onSecondaryItemActionPerform(String name, String? url) =>
      _browser._onSecondaryItemActionPerform(name, url);

  @override
  void onRelationshipValidationResult(
    int relation,
    String requestedOrigin,
    bool result,
  ) => _browser._onRelationshipValidationResult(
    relation,
    requestedOrigin,
    result,
  );

  @override
  void onMessageChannelReady() => _browser._onMessageChannelReady();

  @override
  void onPostMessage(String message) => _browser._onPostMessage(message);

  @override
  void onVerticalScrollEvent(bool isDirectionUp) =>
      _browser._onVerticalScrollEvent(isDirectionUp);

  @override
  void onGreatestScrollPercentageIncreased(int scrollPercentage) =>
      _browser._onGreatestScrollPercentageIncreased(scrollPercentage);

  @override
  void onSessionEnded(bool didUserInteract) =>
      _browser._onSessionEnded(didUserInteract);
}
