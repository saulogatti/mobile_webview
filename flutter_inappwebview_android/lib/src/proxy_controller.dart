// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import 'pigeon/proxy_controller_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidProxyController].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformProxyControllerCreationParams] for
/// more information.
@immutable
class AndroidProxyControllerCreationParams
    extends PlatformProxyControllerCreationParams {
  /// Creates a new [AndroidProxyControllerCreationParams] instance.
  const AndroidProxyControllerCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformProxyControllerCreationParams params,
  ) : super();

  /// Creates a [AndroidProxyControllerCreationParams] instance based on [PlatformProxyControllerCreationParams].
  factory AndroidProxyControllerCreationParams.fromPlatformProxyControllerCreationParams(
    PlatformProxyControllerCreationParams params,
  ) {
    return AndroidProxyControllerCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformProxyController}
class AndroidProxyController extends PlatformProxyController
    implements Disposable {
  /// Creates a new [AndroidProxyController].
  AndroidProxyController(PlatformProxyControllerCreationParams params)
    : super.implementation(
        params is AndroidProxyControllerCreationParams
            ? params
            : AndroidProxyControllerCreationParams.fromPlatformProxyControllerCreationParams(
                params,
              ),
      );

  static final pigeon.ProxyControllerHostApi _hostApi =
      pigeon.ProxyControllerHostApi();

  static AndroidProxyController? _instance;

  ///Gets the [AndroidProxyController] shared instance.
  static AndroidProxyController instance() {
    return (_instance != null) ? _instance! : _init();
  }

  static AndroidProxyController _init() {
    _instance = AndroidProxyController(
      AndroidProxyControllerCreationParams(
        const PlatformProxyControllerCreationParams(),
      ),
    );
    return _instance!;
  }

  static final AndroidProxyController _staticValue = AndroidProxyController(
    AndroidProxyControllerCreationParams(
      const PlatformProxyControllerCreationParams(),
    ),
  );

  /// Provide static access.
  factory AndroidProxyController.static() {
    return _staticValue;
  }

  @override
  Future<void> setProxyOverride({required ProxySettings settings}) async {
    await _hostApi.setProxyOverride(
      pigeon.ProxyOverrideSettings(
        bypassRules: settings.bypassRules,
        directs: settings.directs,
        proxyRules: settings.proxyRules
            .map(
              (rule) => pigeon.ProxyOverrideRule(
                url: rule.url,
                schemeFilter: rule.schemeFilter?.toNativeValue(),
              ),
            )
            .toList(),
        reverseBypassEnabled: settings.reverseBypassEnabled,
        bypassSimpleHostnames: settings.bypassSimpleHostnames,
        removeImplicitRules: settings.removeImplicitRules,
      ),
    );
  }

  @override
  Future<void> clearProxyOverride() => _hostApi.clearProxyOverride();

  @override
  void dispose() {
    // empty
  }
}
