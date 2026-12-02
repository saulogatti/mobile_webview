import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_channel.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_codec.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

/// Object specifying creation parameters for creating a [IOSWebMessagePort].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformWebMessagePortCreationParams] for
/// more information.
@immutable
class IOSWebMessagePortCreationParams extends PlatformWebMessagePortCreationParams {
  /// Creates a new [IOSWebMessagePortCreationParams] instance.
  const IOSWebMessagePortCreationParams({required super.index});

  /// Creates a [IOSWebMessagePortCreationParams] instance based on [PlatformWebMessagePortCreationParams].
  factory IOSWebMessagePortCreationParams.fromPlatformWebMessagePortCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformWebMessagePortCreationParams params,
  ) {
    return IOSWebMessagePortCreationParams(index: params.index);
  }

  @override
  String toString() {
    return 'IOSWebMessagePortCreationParams{index: $index}';
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformWebMessagePort}
class IOSWebMessagePort extends PlatformWebMessagePort {
  WebMessageCallback? _onMessage;
  late IOSWebMessageChannel _webMessageChannel;
  Future<void> _callbackUpdate = Future<void>.value();

  /// Constructs a [IOSWebMessagePort].
  IOSWebMessagePort(PlatformWebMessagePortCreationParams params)
    : super.implementation(
        params is IOSWebMessagePortCreationParams
            ? params
            : IOSWebMessagePortCreationParams.fromPlatformWebMessagePortCreationParams(params),
      );

  @override
  Future<void> setWebMessageCallback(WebMessageCallback? onMessage) {
    final update = _callbackUpdate.then((_) async {
      final api = _webMessageChannel.portApi;
      if (api == null) return;
      final previous = _onMessage;
      // WebKit can deliver queued messages as soon as the native port starts.
      _onMessage = onMessage;
      try {
        await api.setWebMessageCallback(params.index);
      } catch (_) {
        if (_webMessageChannel.portApi != null) _onMessage = previous;
        rethrow;
      }
    });
    _callbackUpdate = update.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return update;
  }

  @override
  Future<void> postMessage(WebMessage message) async {
    await _webMessageChannel.portApi?.postMessage(params.index, encodeWebMessage(message));
  }

  @override
  Future<void> close() async {
    await _webMessageChannel.portApi?.close(params.index);
  }

  @override
  Map<String, dynamic> toMap({EnumMethod? enumMethod}) {
    return {"index": params.index, "webMessageChannelId": _webMessageChannel.params.id};
  }

  @override
  Map<String, dynamic> toJson() {
    return toMap();
  }

  @override
  String toString() {
    return 'IOSWebMessagePort{index: ${params.index}}';
  }
}

extension InternalWebMessagePort on IOSWebMessagePort {
  WebMessageCallback? get onMessage => _onMessage;
  set onMessage(WebMessageCallback? value) => _onMessage = value;

  IOSWebMessageChannel get webMessageChannel => _webMessageChannel;
  set webMessageChannel(IOSWebMessageChannel value) => _webMessageChannel = value;
}
