// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import 'pigeon/service_worker_controller_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidServiceWorkerController].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformServiceWorkerControllerCreationParams] for
/// more information.
@immutable
class AndroidServiceWorkerControllerCreationParams
    extends PlatformServiceWorkerControllerCreationParams {
  /// Creates a new [AndroidServiceWorkerControllerCreationParams] instance.
  const AndroidServiceWorkerControllerCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformServiceWorkerControllerCreationParams params,
  ) : super();

  /// Creates a [AndroidServiceWorkerControllerCreationParams] instance based on [PlatformServiceWorkerControllerCreationParams].
  factory AndroidServiceWorkerControllerCreationParams.fromPlatformServiceWorkerControllerCreationParams(
    PlatformServiceWorkerControllerCreationParams params,
  ) {
    return AndroidServiceWorkerControllerCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformServiceWorkerController}
class AndroidServiceWorkerController extends PlatformServiceWorkerController {
  /// Creates a new [AndroidServiceWorkerController].
  AndroidServiceWorkerController(
    PlatformServiceWorkerControllerCreationParams params,
  ) : super.implementation(
        params is AndroidServiceWorkerControllerCreationParams
            ? params
            : AndroidServiceWorkerControllerCreationParams.fromPlatformServiceWorkerControllerCreationParams(
                params,
              ),
      ) {
    pigeon.ServiceWorkerControllerFlutterApi.setUp(_ServiceWorkerEvents(this));
  }

  static final pigeon.ServiceWorkerControllerHostApi _hostApi =
      pigeon.ServiceWorkerControllerHostApi();

  factory AndroidServiceWorkerController.static() {
    return instance();
  }

  static AndroidServiceWorkerController? _instance;

  ///Gets the [AndroidServiceWorkerController] shared instance.
  static AndroidServiceWorkerController instance() {
    return (_instance != null) ? _instance! : _init();
  }

  static AndroidServiceWorkerController _init() {
    _instance = AndroidServiceWorkerController(
      AndroidServiceWorkerControllerCreationParams(
        const PlatformServiceWorkerControllerCreationParams(),
      ),
    );
    return _instance!;
  }

  ServiceWorkerClient? _serviceWorkerClient;

  @override
  ServiceWorkerClient? get serviceWorkerClient => _serviceWorkerClient;

  @override
  Future<void> setServiceWorkerClient(ServiceWorkerClient? value) async {
    await _hostApi.setServiceWorkerClient(value == null);
    _serviceWorkerClient = value;
  }

  @override
  Future<bool> getAllowContentAccess() => _hostApi.getAllowContentAccess();

  @override
  Future<bool> getAllowFileAccess() => _hostApi.getAllowFileAccess();

  @override
  Future<bool> getBlockNetworkLoads() => _hostApi.getBlockNetworkLoads();

  @override
  Future<CacheMode?> getCacheMode() async {
    return CacheMode.fromNativeValue(await _hostApi.getCacheMode());
  }

  @override
  Future<void> setAllowContentAccess(bool allow) =>
      _hostApi.setAllowContentAccess(allow);

  @override
  Future<void> setAllowFileAccess(bool allow) =>
      _hostApi.setAllowFileAccess(allow);

  @override
  Future<void> setBlockNetworkLoads(bool flag) =>
      _hostApi.setBlockNetworkLoads(flag);

  @override
  Future<void> setCacheMode(CacheMode mode) =>
      _hostApi.setCacheMode(mode.toNativeValue()!);

  void dispose() {
    pigeon.ServiceWorkerControllerFlutterApi.setUp(null);
    if (identical(_instance, this)) {
      _instance = null;
    }
  }
}

class _ServiceWorkerEvents implements pigeon.ServiceWorkerControllerFlutterApi {
  _ServiceWorkerEvents(this._controller);

  final AndroidServiceWorkerController _controller;

  @override
  Future<pigeon.ServiceWorkerResponse?> shouldInterceptRequest(
    pigeon.ServiceWorkerRequest request,
  ) async {
    final shouldInterceptRequest =
        _controller.serviceWorkerClient?.shouldInterceptRequest;
    if (shouldInterceptRequest == null) {
      return null;
    }

    final response = await shouldInterceptRequest(
      WebResourceRequest(
        url: WebUri(request.url),
        headers: request.headers?.cast<String, String>(),
        method: request.method,
        hasGesture: request.hasGesture,
        isForMainFrame: request.isForMainFrame,
        isRedirect: request.isRedirect,
      ),
    );
    if (response == null) {
      return null;
    }
    return pigeon.ServiceWorkerResponse(
      contentType: response.contentType,
      contentEncoding: response.contentEncoding,
      data: response.data,
      headers: response.headers == null
          ? null
          : Map<String?, String?>.from(response.headers!),
      statusCode: response.statusCode,
      reasonPhrase: response.reasonPhrase,
    );
  }
}
