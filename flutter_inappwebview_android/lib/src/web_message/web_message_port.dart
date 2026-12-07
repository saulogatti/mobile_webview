// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import '../pigeon/web_message_channel_api.g.dart' as pigeon;
import 'web_message_channel.dart';

/// Object specifying creation parameters for creating a [AndroidWebMessagePort].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformWebMessagePortCreationParams] for
/// more information.
@immutable
class AndroidWebMessagePortCreationParams
    extends PlatformWebMessagePortCreationParams {
  /// Creates a new [AndroidWebMessagePortCreationParams] instance.
  const AndroidWebMessagePortCreationParams({required super.index});

  /// Creates a [AndroidWebMessagePortCreationParams] instance based on [PlatformWebMessagePortCreationParams].
  factory AndroidWebMessagePortCreationParams.fromPlatformWebMessagePortCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformWebMessagePortCreationParams params,
  ) {
    return AndroidWebMessagePortCreationParams(index: params.index);
  }

  @override
  String toString() {
    return 'AndroidWebMessagePortCreationParams{index: $index}';
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformWebMessagePort}
class AndroidWebMessagePort extends PlatformWebMessagePort {
  WebMessageCallback? _onMessage;
  late AndroidWebMessageChannel _webMessageChannel;

  /// Constructs a [AndroidWebMessagePort].
  AndroidWebMessagePort(PlatformWebMessagePortCreationParams params)
    : super.implementation(
        params is AndroidWebMessagePortCreationParams
            ? params
            : AndroidWebMessagePortCreationParams.fromPlatformWebMessagePortCreationParams(
                params,
              ),
      );

  @override
  Future<void> setWebMessageCallback(WebMessageCallback? onMessage) async {
    await _webMessageChannel.internalHostApi?.setWebMessageCallback(
      params.index,
    );
    _onMessage = onMessage;
  }

  @override
  Future<void> postMessage(WebMessage message) async {
    final data = message.data;
    await _webMessageChannel.internalHostApi?.postMessage(
      params.index,
      pigeon.WebMessageChannelMessage(
        data: data is Uint8List ? null : data?.toString(),
        arrayBuffer: data is Uint8List ? data : null,
        type: message.type.toNativeValue()!,
        ports: (message.ports ?? const <IWebMessagePort>[]).map((port) {
          final map = port.toMap();
          return pigeon.WebMessageChannelPortRef(
            index: map['index'] as int,
            webMessageChannelId: map['webMessageChannelId'] as String,
          );
        }).toList(),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _webMessageChannel.internalHostApi?.close(params.index);
  }

  @override
  Map<String, dynamic> toMap({EnumMethod? enumMethod}) {
    return {
      "index": params.index,
      "webMessageChannelId": _webMessageChannel.params.id,
    };
  }

  @override
  Map<String, dynamic> toJson() {
    return toMap();
  }

  @override
  String toString() {
    return 'AndroidWebMessagePort{index: ${params.index}}';
  }
}

extension InternalWebMessagePort on AndroidWebMessagePort {
  WebMessageCallback? get onMessage => _onMessage;
  set onMessage(WebMessageCallback? value) => _onMessage = value;

  AndroidWebMessageChannel get webMessageChannel => _webMessageChannel;
  set webMessageChannel(AndroidWebMessageChannel value) =>
      _webMessageChannel = value;
}
