// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import '../pigeon/web_message_channel_api.g.dart' as pigeon;
import 'web_message_port.dart';

/// Object specifying creation parameters for creating a [AndroidWebMessageChannel].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformWebMessageChannelCreationParams] for
/// more information.
@immutable
class AndroidWebMessageChannelCreationParams
    extends PlatformWebMessageChannelCreationParams {
  /// Creates a new [AndroidWebMessageChannelCreationParams] instance.
  const AndroidWebMessageChannelCreationParams({
    required super.id,
    required super.port1,
    required super.port2,
  });

  /// Creates a [AndroidWebMessageChannelCreationParams] instance based on [PlatformWebMessageChannelCreationParams].
  factory AndroidWebMessageChannelCreationParams.fromPlatformWebMessageChannelCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformWebMessageChannelCreationParams params,
  ) {
    return AndroidWebMessageChannelCreationParams(
      id: params.id,
      port1: params.port1,
      port2: params.port2,
    );
  }

  @override
  String toString() {
    return 'AndroidWebMessageChannelCreationParams{id: $id, port1: $port1, port2: $port2}';
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformWebMessageChannel}
class AndroidWebMessageChannel extends PlatformWebMessageChannel {
  /// Typed channel to the native side; null for the static instance and after
  /// [dispose], when every call is a no-op like the old closed channel.
  pigeon.WebMessageChannelHostApi? _hostApi;
  String? _suffix;

  /// Constructs a [AndroidWebMessageChannel].
  AndroidWebMessageChannel(PlatformWebMessageChannelCreationParams params)
    : super.implementation(
        params is AndroidWebMessageChannelCreationParams
            ? params
            : AndroidWebMessageChannelCreationParams.fromPlatformWebMessageChannelCreationParams(
                params,
              ),
      ) {
    // The static instance (empty id) has no native channel.
    if (params.id.isNotEmpty) {
      final suffix = params.id;
      _suffix = suffix;
      _hostApi = pigeon.WebMessageChannelHostApi(messageChannelSuffix: suffix);
      pigeon.WebMessageChannelFlutterApi.setUp(
        _WebMessageChannelEvents(this),
        messageChannelSuffix: suffix,
      );
    }
  }

  static final AndroidWebMessageChannel _staticValue = AndroidWebMessageChannel(
    AndroidWebMessageChannelCreationParams(
      id: '',
      port1: AndroidWebMessagePort(
        AndroidWebMessagePortCreationParams(index: 0),
      ),
      port2: AndroidWebMessagePort(
        AndroidWebMessagePortCreationParams(index: 1),
      ),
    ),
  );

  /// Provide static access.
  factory AndroidWebMessageChannel.static() {
    return _staticValue;
  }

  AndroidWebMessagePort get _androidPort1 => port1 as AndroidWebMessagePort;

  AndroidWebMessagePort get _androidPort2 => port2 as AndroidWebMessagePort;

  static AndroidWebMessageChannel? _fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return null;
    }
    var webMessageChannel = AndroidWebMessageChannel(
      AndroidWebMessageChannelCreationParams(
        id: map["id"],
        port1: AndroidWebMessagePort(
          AndroidWebMessagePortCreationParams(index: 0),
        ),
        port2: AndroidWebMessagePort(
          AndroidWebMessagePortCreationParams(index: 1),
        ),
      ),
    );
    webMessageChannel._androidPort1.webMessageChannel = webMessageChannel;
    webMessageChannel._androidPort2.webMessageChannel = webMessageChannel;
    return webMessageChannel;
  }

  void _onMessage(int index, pigeon.WebMessageChannelMessage? apiMessage) {
    var port = index == 0 ? _androidPort1 : _androidPort2;
    if (port.onMessage != null) {
      WebMessage? message = apiMessage != null
          ? WebMessage(
              data: apiMessage.arrayBuffer ?? apiMessage.data,
              type: WebMessageType.fromNativeValue(apiMessage.type)!,
            )
          : null;
      port.onMessage!(message);
    }
  }

  @override
  AndroidWebMessageChannel? fromMap(Map<String, dynamic>? map) {
    return _fromMap(map);
  }

  @override
  void dispose() {
    final suffix = _suffix;
    if (suffix != null) {
      pigeon.WebMessageChannelFlutterApi.setUp(
        null,
        messageChannelSuffix: suffix,
      );
    }
    _hostApi = null;
    _suffix = null;
  }

  @override
  String toString() {
    return 'AndroidWebMessageChannel{id: $id, port1: $port1, port2: $port2}';
  }
}

class _WebMessageChannelEvents implements pigeon.WebMessageChannelFlutterApi {
  _WebMessageChannelEvents(this._channel);

  final AndroidWebMessageChannel _channel;

  @override
  void onMessage(int index, pigeon.WebMessageChannelMessage? message) {
    _channel._onMessage(index, message);
  }
}

extension InternalWebMessageChannel on AndroidWebMessageChannel {
  pigeon.WebMessageChannelHostApi? get internalHostApi => _hostApi;
}
