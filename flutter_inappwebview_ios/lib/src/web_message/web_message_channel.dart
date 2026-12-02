import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_ios/src/web_message/web_message_codec.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_port.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

/// Object specifying creation parameters for creating a [IOSWebMessageChannel].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformWebMessageChannelCreationParams] for
/// more information.
@immutable
class IOSWebMessageChannelCreationParams extends PlatformWebMessageChannelCreationParams {
  /// Creates a new [IOSWebMessageChannelCreationParams] instance.
  const IOSWebMessageChannelCreationParams({required super.id, required super.port1, required super.port2});

  /// Creates a [IOSWebMessageChannelCreationParams] instance based on [PlatformWebMessageChannelCreationParams].
  factory IOSWebMessageChannelCreationParams.fromPlatformWebMessageChannelCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformWebMessageChannelCreationParams params,
  ) {
    return IOSWebMessageChannelCreationParams(id: params.id, port1: params.port1, port2: params.port2);
  }

  @override
  String toString() {
    return 'IOSWebMessageChannelCreationParams{id: $id, port1: $port1, port2: $port2}';
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformWebMessageChannel}
class IOSWebMessageChannel extends PlatformWebMessageChannel {
  final BinaryMessenger? _binaryMessenger;
  pigeon.WebMessagePortHostApi? _portApi;

  /// Constructs a [IOSWebMessageChannel].
  IOSWebMessageChannel(PlatformWebMessageChannelCreationParams params) : this._(params);

  IOSWebMessageChannel._(PlatformWebMessageChannelCreationParams params, {BinaryMessenger? binaryMessenger})
    : _binaryMessenger = binaryMessenger,
      super.implementation(
        params is IOSWebMessageChannelCreationParams
            ? params
            : IOSWebMessageChannelCreationParams.fromPlatformWebMessageChannelCreationParams(params),
      ) {
    if (id.isEmpty) return;
    _portApi = pigeon.WebMessagePortHostApi(binaryMessenger: binaryMessenger, messageChannelSuffix: id);
    pigeon.WebMessageFlutterApi.setUp(
      _WebMessageEvents(this),
      binaryMessenger: binaryMessenger,
      messageChannelSuffix: id,
    );
  }

  static final IOSWebMessageChannel _staticValue = IOSWebMessageChannel(
    IOSWebMessageChannelCreationParams(
      id: '',
      port1: IOSWebMessagePort(const IOSWebMessagePortCreationParams(index: 0)),
      port2: IOSWebMessagePort(const IOSWebMessagePortCreationParams(index: 1)),
    ),
  );

  /// Provide static access.
  factory IOSWebMessageChannel.static() {
    return _staticValue;
  }

  IOSWebMessagePort get _iosPort1 => port1 as IOSWebMessagePort;

  IOSWebMessagePort get _iosPort2 => port2 as IOSWebMessagePort;

  static IOSWebMessageChannel _fromId(String id, {BinaryMessenger? binaryMessenger}) {
    final webMessageChannel = IOSWebMessageChannel._(
      IOSWebMessageChannelCreationParams(
        id: id,
        port1: IOSWebMessagePort(const IOSWebMessagePortCreationParams(index: 0)),
        port2: IOSWebMessagePort(const IOSWebMessagePortCreationParams(index: 1)),
      ),
      binaryMessenger: binaryMessenger,
    );
    webMessageChannel._iosPort1.webMessageChannel = webMessageChannel;
    webMessageChannel._iosPort2.webMessageChannel = webMessageChannel;
    return webMessageChannel;
  }

  @override
  IOSWebMessageChannel? fromMap(Map<String, dynamic>? map) {
    final id = map?['id'];
    return id is String ? _fromId(id) : null;
  }

  @override
  void dispose() {
    if (_portApi == null) return;
    _portApi = null;
    pigeon.WebMessageFlutterApi.setUp(null, binaryMessenger: _binaryMessenger, messageChannelSuffix: id);
    if (port1 case final IOSWebMessagePort port) port.onMessage = null;
    if (port2 case final IOSWebMessagePort port) port.onMessage = null;
  }

  @override
  String toString() {
    return 'IOSWebMessageChannel{id: $id, port1: $port1, port2: $port2}';
  }
}

extension InternalWebMessageChannel on IOSWebMessageChannel {
  static IOSWebMessageChannel fromId(String id, {required BinaryMessenger binaryMessenger}) =>
      IOSWebMessageChannel._fromId(id, binaryMessenger: binaryMessenger);

  pigeon.WebMessagePortHostApi? get portApi => _portApi;
}

class _WebMessageEvents extends pigeon.WebMessageFlutterApi {
  _WebMessageEvents(this.channel);

  final IOSWebMessageChannel channel;

  @override
  Future<void> onMessage(int index, pigeon.WebMessagePayload payload) async {
    if (channel._portApi == null) return;
    final port = switch (index) {
      0 => channel.port1,
      1 => channel.port2,
      _ => null,
    };
    if (port is! IOSWebMessagePort) return;
    port.onMessage?.call(decodeWebMessagePayload(payload));
  }
}
