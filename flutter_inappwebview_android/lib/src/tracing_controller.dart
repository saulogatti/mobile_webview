// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import 'pigeon/tracing_controller_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidTracingController].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformTracingControllerCreationParams] for
/// more information.
@immutable
class AndroidTracingControllerCreationParams
    extends PlatformTracingControllerCreationParams {
  /// Creates a new [AndroidTracingControllerCreationParams] instance.
  const AndroidTracingControllerCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformTracingControllerCreationParams params,
  ) : super();

  /// Creates a [AndroidTracingControllerCreationParams] instance based on [PlatformTracingControllerCreationParams].
  factory AndroidTracingControllerCreationParams.fromPlatformTracingControllerCreationParams(
    PlatformTracingControllerCreationParams params,
  ) {
    return AndroidTracingControllerCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformTracingController}
class AndroidTracingController extends PlatformTracingController {
  /// Creates a new [AndroidTracingController].
  AndroidTracingController(PlatformTracingControllerCreationParams params)
    : super.implementation(
        params is AndroidTracingControllerCreationParams
            ? params
            : AndroidTracingControllerCreationParams.fromPlatformTracingControllerCreationParams(
                params,
              ),
      );

  static final pigeon.TracingControllerHostApi _hostApi =
      pigeon.TracingControllerHostApi();

  static AndroidTracingController? _instance;

  ///Gets the [AndroidTracingController] shared instance.
  static AndroidTracingController instance() {
    return (_instance != null) ? _instance! : _init();
  }

  static AndroidTracingController _init() {
    _instance = AndroidTracingController(
      AndroidTracingControllerCreationParams(
        const PlatformTracingControllerCreationParams(),
      ),
    );
    return _instance!;
  }

  static final AndroidTracingController _staticValue = AndroidTracingController(
    AndroidTracingControllerCreationParams(
      const PlatformTracingControllerCreationParams(),
    ),
  );

  /// Provide static access.
  factory AndroidTracingController.static() {
    return _staticValue;
  }

  @override
  Future<void> start({required TracingSettings settings}) async {
    await _hostApi.start(Map<String?, Object?>.from(settings.toMap()));
  }

  @override
  Future<bool> stop({String? filePath}) async {
    return await _hostApi.stop(filePath);
  }

  @override
  Future<bool> isTracing() async {
    return await _hostApi.isTracing();
  }

  void dispose() {
    // empty
  }
}
