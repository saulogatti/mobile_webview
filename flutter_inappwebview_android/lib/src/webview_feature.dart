// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import 'pigeon/webview_feature_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidWebViewFeature].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformWebViewFeatureCreationParams] for
/// more information.
@immutable
class AndroidWebViewFeatureCreationParams
    extends PlatformWebViewFeatureCreationParams {
  /// Creates a new [AndroidWebViewFeatureCreationParams] instance.
  const AndroidWebViewFeatureCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformWebViewFeatureCreationParams params,
  ) : super();

  /// Creates a [AndroidWebViewFeatureCreationParams] instance based on [PlatformWebViewFeatureCreationParams].
  factory AndroidWebViewFeatureCreationParams.fromPlatformWebViewFeatureCreationParams(
    PlatformWebViewFeatureCreationParams params,
  ) {
    return AndroidWebViewFeatureCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformWebViewFeature}
class AndroidWebViewFeature extends PlatformWebViewFeature {
  /// Creates a new [AndroidWebViewFeature].
  AndroidWebViewFeature(PlatformWebViewFeatureCreationParams params)
    : super.implementation(
        params is AndroidWebViewFeatureCreationParams
            ? params
            : AndroidWebViewFeatureCreationParams.fromPlatformWebViewFeatureCreationParams(
                params,
              ),
      );

  static final pigeon.WebViewFeatureHostApi _hostApi =
      pigeon.WebViewFeatureHostApi();

  factory AndroidWebViewFeature.static() {
    return instance();
  }

  static AndroidWebViewFeature? _instance;

  ///Gets the [AndroidWebViewFeature] shared instance.
  static AndroidWebViewFeature instance() {
    return (_instance != null) ? _instance! : _init();
  }

  static AndroidWebViewFeature _init() {
    _instance = AndroidWebViewFeature(
      AndroidWebViewFeatureCreationParams(
        const PlatformWebViewFeatureCreationParams(),
      ),
    );
    return _instance!;
  }

  @override
  Future<bool> isFeatureSupported(WebViewFeature feature) async {
    return await _hostApi.isFeatureSupported(feature.toNativeValue());
  }

  @override
  Future<bool> isStartupFeatureSupported(WebViewFeature startupFeature) async {
    return await _hostApi.isStartupFeatureSupported(
      startupFeature.toNativeValue(),
    );
  }

  void dispose() {
    // empty
  }
}
