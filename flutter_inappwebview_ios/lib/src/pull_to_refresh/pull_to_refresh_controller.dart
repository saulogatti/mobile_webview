import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

/// Object specifying creation parameters for creating a [IOSPullToRefreshController].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformPullToRefreshControllerCreationParams] for
/// more information.
class IOSPullToRefreshControllerCreationParams extends PlatformPullToRefreshControllerCreationParams {
  /// Creates a new [IOSPullToRefreshControllerCreationParams] instance.
  IOSPullToRefreshControllerCreationParams({super.onRefresh, super.settings});

  /// Creates a [IOSPullToRefreshControllerCreationParams] instance based on [PlatformPullToRefreshControllerCreationParams].
  factory IOSPullToRefreshControllerCreationParams.fromPlatformPullToRefreshControllerCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformPullToRefreshControllerCreationParams params,
  ) {
    return IOSPullToRefreshControllerCreationParams(onRefresh: params.onRefresh, settings: params.settings);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformPullToRefreshController}
class IOSPullToRefreshController extends PlatformPullToRefreshController {
  /// Constructs a [IOSPullToRefreshController].
  IOSPullToRefreshController(PlatformPullToRefreshControllerCreationParams params)
    : super.implementation(
        params is IOSPullToRefreshControllerCreationParams
            ? params
            : IOSPullToRefreshControllerCreationParams.fromPlatformPullToRefreshControllerCreationParams(
                params,
              ),
      );

  static final IOSPullToRefreshController _staticValue = IOSPullToRefreshController(
    IOSPullToRefreshControllerCreationParams(),
  );

  /// Provide static access.
  factory IOSPullToRefreshController.static() {
    return _staticValue;
  }

  String? _channelSuffix;
  pigeon.PullToRefreshHostApi? _hostApi;

  pigeon.PullToRefreshHostApi? get _refreshApi {
    assert(_hostApi != null, 'A $runtimeType was used before attachment or after disposal.');
    return _hostApi;
  }

  void _onRefresh() {
    debugLog(
      className: runtimeType.toString(),
      debugLoggingSettings: PlatformPullToRefreshController.debugLoggingSettings,
      method: 'onRefresh',
      args: const <String, Object?>{},
    );
    onRefresh?.call();
  }

  @override
  Future<void> setEnabled(bool enabled) async => await _refreshApi?.setEnabled(enabled);

  @override
  Future<bool> isEnabled() async => await _refreshApi?.isEnabled() ?? false;

  @override
  Future<void> beginRefreshing() async => await _refreshApi?.setRefreshing(true);

  @override
  Future<void> endRefreshing() async => await _refreshApi?.setRefreshing(false);

  @override
  Future<bool> isRefreshing() async => await _refreshApi?.isRefreshing() ?? false;

  @override
  Future<void> setColor(Color color) async => await _refreshApi?.setColor(color.toHex());

  @override
  Future<void> setBackgroundColor(Color color) async => await _refreshApi?.setBackgroundColor(color.toHex());

  @override
  Future<void> setStyledTitle(AttributedString attributedTitle) async =>
      await _refreshApi?.setStyledTitle(attributedTitle.toMap());

  @override
  void dispose({bool isKeepAlive = false}) {
    final suffix = _channelSuffix;
    if (suffix == null) return;
    _channelSuffix = null;
    _hostApi = null;
    pigeon.PullToRefreshFlutterApi.setUp(null, messageChannelSuffix: suffix);
  }
}

class _PullToRefreshEvents implements pigeon.PullToRefreshFlutterApi {
  _PullToRefreshEvents(this._onRefresh);

  final VoidCallback _onRefresh;

  @override
  Future<void> onRefresh() async => _onRefresh();
}

extension InternalPullToRefreshController on IOSPullToRefreshController {
  void init(dynamic id) {
    final suffix = 'com.pichillilorenzo/flutter_inappwebview_pull_to_refresh_$id';
    if (_channelSuffix == suffix) return;
    dispose();
    _channelSuffix = suffix;
    _hostApi = pigeon.PullToRefreshHostApi(messageChannelSuffix: suffix);
    pigeon.PullToRefreshFlutterApi.setUp(_PullToRefreshEvents(_onRefresh), messageChannelSuffix: suffix);
  }
}
