// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:ui';

import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import '../pigeon/pull_to_refresh_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidPullToRefreshController].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformPullToRefreshControllerCreationParams] for
/// more information.
class AndroidPullToRefreshControllerCreationParams
    extends PlatformPullToRefreshControllerCreationParams {
  /// Creates a new [AndroidPullToRefreshControllerCreationParams] instance.
  AndroidPullToRefreshControllerCreationParams({
    super.onRefresh,
    super.settings,
  });

  /// Creates a [AndroidPullToRefreshControllerCreationParams] instance based on [PlatformPullToRefreshControllerCreationParams].
  factory AndroidPullToRefreshControllerCreationParams.fromPlatformPullToRefreshControllerCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformPullToRefreshControllerCreationParams params,
  ) {
    return AndroidPullToRefreshControllerCreationParams(
      onRefresh: params.onRefresh,
      settings: params.settings,
    );
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformPullToRefreshController}
class AndroidPullToRefreshController extends PlatformPullToRefreshController {
  /// Constructs a [AndroidPullToRefreshController].
  AndroidPullToRefreshController(
    PlatformPullToRefreshControllerCreationParams params,
  ) : super.implementation(
        params is AndroidPullToRefreshControllerCreationParams
            ? params
            : AndroidPullToRefreshControllerCreationParams.fromPlatformPullToRefreshControllerCreationParams(
                params,
              ),
      );

  static final AndroidPullToRefreshController _staticValue =
      AndroidPullToRefreshController(
        AndroidPullToRefreshControllerCreationParams(),
      );

  /// Provide static access.
  factory AndroidPullToRefreshController.static() {
    return _staticValue;
  }

  /// Set by [InternalPullToRefreshController.init]; null before it and after
  /// [dispose], when every call is a no-op like the old closed channel.
  pigeon.PullToRefreshHostApi? _hostApi;
  String? _suffix;

  void _debugLog(String method, dynamic args) {
    debugLog(
      className: runtimeType.toString(),
      debugLoggingSettings:
          PlatformPullToRefreshController.debugLoggingSettings,
      method: method,
      args: args,
    );
  }

  void _onRefresh() {
    _debugLog('onRefresh', null);
    if (params.onRefresh != null) params.onRefresh!();
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    await _hostApi?.setEnabled(enabled);
  }

  @override
  Future<bool> isEnabled() async {
    return await _hostApi?.isEnabled() ?? false;
  }

  @override
  Future<void> beginRefreshing() async {
    await _hostApi?.setRefreshing(true);
  }

  @override
  Future<void> endRefreshing() async {
    await _hostApi?.setRefreshing(false);
  }

  @override
  Future<bool> isRefreshing() async {
    return await _hostApi?.isRefreshing() ?? false;
  }

  @override
  Future<void> setColor(Color color) async {
    await _hostApi?.setColor(color.toHex());
  }

  @override
  Future<void> setBackgroundColor(Color color) async {
    await _hostApi?.setBackgroundColor(color.toHex());
  }

  @override
  Future<void> setDistanceToTriggerSync(int distanceToTriggerSync) async {
    await _hostApi?.setDistanceToTriggerSync(distanceToTriggerSync);
  }

  @override
  Future<void> setSlingshotDistance(int slingshotDistance) async {
    await _hostApi?.setSlingshotDistance(slingshotDistance);
  }

  @override
  Future<int> getDefaultSlingshotDistance() async {
    return await _hostApi?.getDefaultSlingshotDistance() ?? 0;
  }

  @Deprecated("Use setIndicatorSize instead")
  @override
  Future<void> setSize(AndroidPullToRefreshSize size) async {
    await _hostApi?.setSize(size.toNativeValue()!);
  }

  @override
  Future<void> setIndicatorSize(PullToRefreshSize size) async {
    await _hostApi?.setSize(size.toNativeValue()!);
  }

  @override
  void dispose({bool isKeepAlive = false}) {
    final suffix = _suffix;
    // With keep-alive the native layout survives, so its events keep flowing
    // to this controller (the old channel handler was kept too).
    if (suffix != null && !isKeepAlive) {
      pigeon.PullToRefreshFlutterApi.setUp(null, messageChannelSuffix: suffix);
    }
    _hostApi = null;
    _suffix = null;
  }
}

class _PullToRefreshEvents implements pigeon.PullToRefreshFlutterApi {
  _PullToRefreshEvents(this._controller);

  final AndroidPullToRefreshController _controller;

  @override
  void onRefresh() {
    _controller._onRefresh();
  }
}

extension InternalPullToRefreshController on AndroidPullToRefreshController {
  void init(dynamic id) {
    final suffix = '$id';
    _suffix = suffix;
    _hostApi = pigeon.PullToRefreshHostApi(messageChannelSuffix: suffix);
    pigeon.PullToRefreshFlutterApi.setUp(
      _PullToRefreshEvents(this),
      messageChannelSuffix: suffix,
    );
  }
}
