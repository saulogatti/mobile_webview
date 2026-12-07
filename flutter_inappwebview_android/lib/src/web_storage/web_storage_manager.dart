// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import '../pigeon/web_storage_manager_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidWebStorageManager].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformWebStorageManagerCreationParams] for
/// more information.
@immutable
class AndroidWebStorageManagerCreationParams
    extends PlatformWebStorageManagerCreationParams {
  /// Creates a new [AndroidWebStorageManagerCreationParams] instance.
  const AndroidWebStorageManagerCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformWebStorageManagerCreationParams params,
  ) : super();

  /// Creates a [AndroidWebStorageManagerCreationParams] instance based on [PlatformWebStorageManagerCreationParams].
  factory AndroidWebStorageManagerCreationParams.fromPlatformWebStorageManagerCreationParams(
    PlatformWebStorageManagerCreationParams params,
  ) {
    return AndroidWebStorageManagerCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformWebStorageManager}
class AndroidWebStorageManager extends PlatformWebStorageManager {
  /// Creates a new [AndroidWebStorageManager].
  AndroidWebStorageManager(PlatformWebStorageManagerCreationParams params)
    : super.implementation(
        params is AndroidWebStorageManagerCreationParams
            ? params
            : AndroidWebStorageManagerCreationParams.fromPlatformWebStorageManagerCreationParams(
                params,
              ),
      );

  static final pigeon.WebStorageManagerHostApi _hostApi =
      pigeon.WebStorageManagerHostApi();

  static AndroidWebStorageManager? _instance;

  ///Gets the WebStorage manager shared instance.
  static AndroidWebStorageManager instance() {
    return (_instance != null) ? _instance! : _init();
  }

  static AndroidWebStorageManager _init() {
    _instance = AndroidWebStorageManager(
      AndroidWebStorageManagerCreationParams(
        const PlatformWebStorageManagerCreationParams(),
      ),
    );
    return _instance!;
  }

  static AndroidWebStorageManager? _static;

  /// Provide static access.
  factory AndroidWebStorageManager.static() {
    _static ??= AndroidWebStorageManager(
      AndroidWebStorageManagerCreationParams(
        const PlatformWebStorageManagerCreationParams(),
      ),
    );
    return _static!;
  }

  @override
  Future<List<WebStorageOrigin>> getOrigins() async {
    final origins = await _hostApi.getOrigins();
    return origins
        .map(
          (origin) => WebStorageOrigin(
            origin: origin.origin,
            quota: origin.quota,
            usage: origin.usage,
          ),
        )
        .toList();
  }

  @override
  Future<void> deleteAllData() async {
    await _hostApi.deleteAllData();
  }

  @override
  Future<void> deleteOrigin({required String origin}) async {
    await _hostApi.deleteOrigin(origin);
  }

  @override
  Future<int> getQuotaForOrigin({required String origin}) async {
    return await _hostApi.getQuotaForOrigin(origin) ?? 0;
  }

  @override
  Future<int> getUsageForOrigin({required String origin}) async {
    return await _hostApi.getUsageForOrigin(origin) ?? 0;
  }

  void dispose() {
    // empty
  }
}
