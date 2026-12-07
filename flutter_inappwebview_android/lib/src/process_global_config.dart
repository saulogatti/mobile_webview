// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import 'pigeon/process_global_config_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidProcessGlobalConfig].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformProcessGlobalConfigCreationParams] for
/// more information.
@immutable
class AndroidProcessGlobalConfigCreationParams
    extends PlatformProcessGlobalConfigCreationParams {
  /// Creates a new [AndroidProcessGlobalConfigCreationParams] instance.
  const AndroidProcessGlobalConfigCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformProcessGlobalConfigCreationParams params,
  ) : super();

  /// Creates a [AndroidProcessGlobalConfigCreationParams] instance based on [PlatformProcessGlobalConfigCreationParams].
  factory AndroidProcessGlobalConfigCreationParams.fromPlatformProcessGlobalConfigCreationParams(
    PlatformProcessGlobalConfigCreationParams params,
  ) {
    return AndroidProcessGlobalConfigCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformProcessGlobalConfig}
class AndroidProcessGlobalConfig extends PlatformProcessGlobalConfig
    implements Disposable {
  /// Creates a new [AndroidProcessGlobalConfig].
  AndroidProcessGlobalConfig(PlatformProcessGlobalConfigCreationParams params)
    : super.implementation(
        params is AndroidProcessGlobalConfigCreationParams
            ? params
            : AndroidProcessGlobalConfigCreationParams.fromPlatformProcessGlobalConfigCreationParams(
                params,
              ),
      );

  static final pigeon.ProcessGlobalConfigHostApi _hostApi =
      pigeon.ProcessGlobalConfigHostApi();

  static AndroidProcessGlobalConfig? _instance;

  ///Gets the [AndroidProcessGlobalConfig] shared instance.
  static AndroidProcessGlobalConfig instance() {
    return (_instance != null) ? _instance! : _init();
  }

  static AndroidProcessGlobalConfig _init() {
    _instance = AndroidProcessGlobalConfig(
      AndroidProcessGlobalConfigCreationParams(
        const PlatformProcessGlobalConfigCreationParams(),
      ),
    );
    return _instance!;
  }

  static final AndroidProcessGlobalConfig _staticValue =
      AndroidProcessGlobalConfig(
        AndroidProcessGlobalConfigCreationParams(
          const PlatformProcessGlobalConfigCreationParams(),
        ),
      );

  /// Provide static access.
  factory AndroidProcessGlobalConfig.static() {
    return _staticValue;
  }

  @override
  Future<void> apply({required ProcessGlobalConfigSettings settings}) async {
    await _hostApi.apply(Map<String?, Object?>.from(settings.toMap()));
  }

  @override
  void dispose() {
    // empty
  }
}
