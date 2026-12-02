import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

/// Object specifying creation parameters for creating a [IOSPrintJobController].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformPrintJobControllerCreationParams] for
/// more information.
@immutable
class IOSPrintJobControllerCreationParams extends PlatformPrintJobControllerCreationParams {
  /// Creates a new [IOSPrintJobControllerCreationParams] instance.
  const IOSPrintJobControllerCreationParams({required super.id});

  /// Creates a [IOSPrintJobControllerCreationParams] instance based on [PlatformPrintJobControllerCreationParams].
  factory IOSPrintJobControllerCreationParams.fromPlatformPrintJobControllerCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformPrintJobControllerCreationParams params,
  ) {
    return IOSPrintJobControllerCreationParams(id: params.id);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformPrintJobController}
class IOSPrintJobController extends PlatformPrintJobController {
  /// Constructs a [IOSPrintJobController].
  IOSPrintJobController(PlatformPrintJobControllerCreationParams params)
    : super.implementation(
        params is IOSPrintJobControllerCreationParams
            ? params
            : IOSPrintJobControllerCreationParams.fromPlatformPrintJobControllerCreationParams(params),
      ) {
    _hostApi = pigeon.PrintJobHostApi(messageChannelSuffix: _channelSuffix);
    pigeon.PrintJobFlutterApi.setUp(
      _PrintJobEvents((completed, error) async {
        if (_hostApi != null) await onComplete?.call(completed, error);
      }),
      messageChannelSuffix: _channelSuffix,
    );
  }

  static final IOSPrintJobController _staticValue = IOSPrintJobController(
    const IOSPrintJobControllerCreationParams(id: ''),
  );

  /// Provide static access.
  factory IOSPrintJobController.static() {
    return _staticValue;
  }

  String get _channelSuffix => 'com.pichillilorenzo/flutter_inappwebview_printjobcontroller_$id';

  pigeon.PrintJobHostApi? _hostApi;
  Future<void>? _pendingDispose;

  pigeon.PrintJobHostApi? get _activeApi {
    assert(_hostApi != null, 'A $runtimeType was used after being disposed.');
    return _hostApi;
  }

  @override
  Future<void> dismiss({bool animated = true}) async => await _activeApi?.dismiss(animated);

  @override
  Future<PrintJobInfo?> getInfo() async => PrintJobInfo.fromMap(await _activeApi?.getInfo());

  @override
  Future<void> dispose() {
    final api = _hostApi;
    if (api == null) return Future<void>.value();
    return _pendingDispose ??= _dispose(api).whenComplete(() => _pendingDispose = null);
  }

  Future<void> _dispose(pigeon.PrintJobHostApi api) async {
    await api.dispose();
    _hostApi = null;
    pigeon.PrintJobFlutterApi.setUp(null, messageChannelSuffix: _channelSuffix);
  }
}

class _PrintJobEvents implements pigeon.PrintJobFlutterApi {
  _PrintJobEvents(this._onComplete);

  final Future<void> Function(bool completed, String? error) _onComplete;

  @override
  Future<void> onComplete(bool completed, String? error) => _onComplete(completed, error);
}
