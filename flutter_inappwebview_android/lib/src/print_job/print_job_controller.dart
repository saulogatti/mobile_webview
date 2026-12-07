// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'package:flutter/foundation.dart';

import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import '../pigeon/print_job_controller_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidPrintJobController].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformPrintJobControllerCreationParams] for
/// more information.
@immutable
class AndroidPrintJobControllerCreationParams
    extends PlatformPrintJobControllerCreationParams {
  /// Creates a new [AndroidPrintJobControllerCreationParams] instance.
  const AndroidPrintJobControllerCreationParams({required super.id});

  /// Creates a [AndroidPrintJobControllerCreationParams] instance based on [PlatformPrintJobControllerCreationParams].
  factory AndroidPrintJobControllerCreationParams.fromPlatformPrintJobControllerCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformPrintJobControllerCreationParams params,
  ) {
    return AndroidPrintJobControllerCreationParams(id: params.id);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformPrintJobController}
class AndroidPrintJobController extends PlatformPrintJobController {
  /// Constructs a [AndroidPrintJobController].
  AndroidPrintJobController(PlatformPrintJobControllerCreationParams params)
    : _hostApi = pigeon.PrintJobControllerHostApi(
        messageChannelSuffix: params.id,
      ),
      super.implementation(
        params is AndroidPrintJobControllerCreationParams
            ? params
            : AndroidPrintJobControllerCreationParams.fromPlatformPrintJobControllerCreationParams(
                params,
              ),
      ) {
    pigeon.PrintJobControllerFlutterApi.setUp(
      _PrintJobEvents(this),
      messageChannelSuffix: params.id,
    );
  }

  /// Null after [dispose], so later calls are no-ops as with the old channel.
  pigeon.PrintJobControllerHostApi? _hostApi;

  static final AndroidPrintJobController _staticValue =
      AndroidPrintJobController(
        AndroidPrintJobControllerCreationParams(id: ''),
      );

  /// Provide static access.
  factory AndroidPrintJobController.static() {
    return _staticValue;
  }

  @override
  Future<void> cancel() async => _hostApi?.cancel();

  @override
  Future<void> restart() async => _hostApi?.restart();

  @override
  Future<PrintJobInfo?> getInfo() async {
    final info = await _hostApi?.getInfo();
    if (info == null) {
      return null;
    }
    return PrintJobInfo.fromMap(<String, dynamic>{
      'state': info.state,
      'copies': info.copies,
      'numberOfPages': info.numberOfPages,
      'creationTime': info.creationTime,
      'label': info.label,
      'printer': <String, dynamic>{'id': info.printerId},
      'attributes': info.attributes?.cast<String, dynamic>(),
    });
  }

  @override
  Future<void> dispose() async {
    final hostApi = _hostApi;
    _hostApi = null;
    try {
      await hostApi?.dispose();
    } finally {
      pigeon.PrintJobControllerFlutterApi.setUp(
        null,
        messageChannelSuffix: params.id,
      );
    }
  }
}

class _PrintJobEvents implements pigeon.PrintJobControllerFlutterApi {
  _PrintJobEvents(this._controller);

  final AndroidPrintJobController _controller;

  @override
  void onComplete(bool completed, String? error) {
    _controller.onComplete?.call(completed, error);
  }
}
