import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

///{@macro flutter_inappwebview_platform_interface.PlatformChromeSafariBrowser}
class IOSChromeSafariBrowser extends PlatformChromeSafariBrowser {
  static final IOSChromeSafariBrowser _staticValue = IOSChromeSafariBrowser(
    const IOSChromeSafariBrowserCreationParams(),
  );

  static final _managerApi = pigeon.SafariBrowserManagerHostApi();

  @override
  final String id = IdGenerator.generate();

  final Map<int, ChromeSafariBrowserMenuItem> _menuItems = HashMap();

  String get _channelName => 'com.pichillilorenzo/flutter_chromesafaribrowser_$id';

  _SafariBrowserSession? _session;

  /// Constructs a [IOSChromeSafariBrowser].
  IOSChromeSafariBrowser(PlatformChromeSafariBrowserCreationParams params)
    : super.implementation(
        params is IOSChromeSafariBrowserCreationParams
            ? params
            : IOSChromeSafariBrowserCreationParams.fromPlatformChromeSafariBrowserCreationParams(params),
      );

  /// Provide static access.
  factory IOSChromeSafariBrowser.static() {
    return _staticValue;
  }

  @override
  void addMenuItem(ChromeSafariBrowserMenuItem menuItem) {
    _menuItems[menuItem.id] = menuItem;
  }

  @override
  void addMenuItems(List<ChromeSafariBrowserMenuItem> menuItems) {
    for (final menuItem in menuItems) {
      _menuItems[menuItem.id] = menuItem;
    }
  }

  @override
  Future<void> clearWebsiteData() => _managerApi.clearWebsiteData();

  @override
  Future<void> close() {
    final session = _session;
    if (session == null) return Future<void>.value();
    return session.closing ??= _close(session);
  }

  Future<void> _close(_SafariBrowserSession session) async {
    try {
      await session.opening;
      if (!identical(_session, session)) return;
      await session.api.close();
      await session.closed.future;
    } finally {
      session.closing = null;
    }
  }

  @override
  @mustCallSuper
  void dispose() {
    super.dispose();
    final session = _session;
    if (session != null) _releaseSession(session);
  }

  @override
  Future<void> invalidatePrewarmingToken(PrewarmingToken prewarmingToken) =>
      _managerApi.invalidatePrewarmingToken(prewarmingToken.id);

  @override
  Future<bool> isAvailable() => _managerApi.isAvailable();

  @override
  bool isOpened() => _session != null;

  @override
  Future<void> open({
    WebUri? url,
    Map<String, String>? headers,
    List<WebUri>? otherLikelyURLs,
    WebUri? referrer,
    ChromeSafariBrowserSettings? settings,
  }) async {
    if (isOpened()) throw StateError('The browser is already opened.');
    if (url == null || !const ['http', 'https'].contains(url.scheme) || url.host.isEmpty) {
      throw ArgumentError.value(url, 'url', 'Safari requires an HTTP or HTTPS URL.');
    }

    final request = pigeon.SafariBrowserOpenRequest(
      id: id,
      url: url.toString(),
      settings: (settings ?? ChromeSafariBrowserSettings()).toMap(),
      menuItems: [
        for (final item in _menuItems.values)
          pigeon.SafariBrowserMenuItem(id: item.id, label: item.label, image: item.image?.toMap()),
      ],
    );
    final session = _SafariBrowserSession(_channelName);
    _session = session;
    try {
      pigeon.SafariBrowserFlutterApi.setUp(
        _SafariBrowserEvents(this, session),
        messageChannelSuffix: _channelName,
      );
      await (session.opening = _managerApi.open(request));
    } catch (_) {
      _releaseSession(session);
      rethrow;
    }
  }

  @override
  Future<PrewarmingToken?> prewarmConnections(List<WebUri> urls) async {
    final id = await _managerApi.prewarmConnections([for (final url in urls) url.toString()]);
    return PrewarmingToken(id: id);
  }

  void _debugLog(String method, Map<String, Object?> args) {
    debugLog(
      className: runtimeType.toString(),
      id: id,
      debugLoggingSettings: PlatformChromeSafariBrowser.debugLoggingSettings,
      method: method,
      args: args,
    );
  }

  void _releaseSession(_SafariBrowserSession session) {
    if (!identical(_session, session)) return;
    _session = null;
    pigeon.SafariBrowserFlutterApi.setUp(null, messageChannelSuffix: _channelName);
    session.closed.complete();
  }
}

class _SafariBrowserSession {
  _SafariBrowserSession(String suffix) : api = pigeon.SafariBrowserHostApi(messageChannelSuffix: suffix);

  final pigeon.SafariBrowserHostApi api;
  final closed = Completer<void>();
  Future<void>? opening;
  Future<void>? closing;
}

class _SafariBrowserEvents implements pigeon.SafariBrowserFlutterApi {
  _SafariBrowserEvents(this.browser, this.session);

  final IOSChromeSafariBrowser browser;
  final _SafariBrowserSession session;

  void _dispatch(String event, Map<String, Object?> args, VoidCallback callback) {
    if (!identical(browser._session, session)) return;
    browser._debugLog(event, args);
    callback();
  }

  @override
  Future<void> onOpened() async => _dispatch('onOpened', const {}, () => browser.eventHandler?.onOpened());

  @override
  Future<void> onCompletedInitialLoad(bool didLoadSuccessfully) async =>
      _dispatch('onCompletedInitialLoad', {'didLoadSuccessfully': didLoadSuccessfully}, () {
        browser.eventHandler?.onCompletedInitialLoad(didLoadSuccessfully);
      });

  @override
  Future<void> onInitialLoadDidRedirect(String url) async =>
      _dispatch('onInitialLoadDidRedirect', {'url': url}, () {
        browser.eventHandler?.onInitialLoadDidRedirect(WebUri(url));
      });

  @override
  Future<void> onWillOpenInBrowser() async =>
      _dispatch('onWillOpenInBrowser', const {}, () => browser.eventHandler?.onWillOpenInBrowser());

  @override
  Future<void> onClosed() async => _dispatch('onClosed', const {}, () {
    browser._releaseSession(session);
    browser.eventHandler?.onClosed();
  });

  @override
  Future<void> onItemActionPerform(int id, String url, String? title) async =>
      _dispatch('onItemActionPerform', {'id': id, 'url': url, 'title': title}, () {
        browser._menuItems[id]?.onClick?.call(WebUri(url), title ?? '');
      });
}

/// Object specifying creation parameters for creating a [IOSChromeSafariBrowser].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformChromeSafariBrowserCreationParams] for
/// more information.
@immutable
class IOSChromeSafariBrowserCreationParams extends PlatformChromeSafariBrowserCreationParams {
  /// Creates a new [IOSChromeSafariBrowserCreationParams] instance.
  const IOSChromeSafariBrowserCreationParams();

  /// Creates a [IOSChromeSafariBrowserCreationParams] instance based on [PlatformChromeSafariBrowserCreationParams].
  factory IOSChromeSafariBrowserCreationParams.fromPlatformChromeSafariBrowserCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformChromeSafariBrowserCreationParams params,
  ) {
    return const IOSChromeSafariBrowserCreationParams();
  }
}
