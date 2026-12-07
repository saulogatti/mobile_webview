// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import '../pigeon/web_message_listener_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidWebMessageListener].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformWebMessageListenerCreationParams] for
/// more information.
@immutable
class AndroidWebMessageListenerCreationParams
    extends PlatformWebMessageListenerCreationParams {
  /// Creates a new [AndroidWebMessageListenerCreationParams] instance.
  const AndroidWebMessageListenerCreationParams({
    required this.allowedOriginRules,
    required super.jsObjectName,
    super.onPostMessage,
  });

  /// Creates a [AndroidWebMessageListenerCreationParams] instance based on [PlatformWebMessageListenerCreationParams].
  factory AndroidWebMessageListenerCreationParams.fromPlatformWebMessageListenerCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformWebMessageListenerCreationParams params,
  ) {
    return AndroidWebMessageListenerCreationParams(
      allowedOriginRules: params.allowedOriginRules ?? {"*"},
      jsObjectName: params.jsObjectName,
      onPostMessage: params.onPostMessage,
    );
  }

  @override
  final Set<String> allowedOriginRules;

  @override
  String toString() {
    return 'AndroidWebMessageListenerCreationParams{jsObjectName: $jsObjectName, allowedOriginRules: $allowedOriginRules, onPostMessage: $onPostMessage}';
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformWebMessageListener}
class AndroidWebMessageListener extends PlatformWebMessageListener {
  /// Typed channel to the native listener (`messageChannelSuffix` = [_id]);
  /// null after [dispose], when every call is a no-op like the old closed
  /// channel.
  pigeon.WebMessageListenerHostApi? _hostApi;

  /// Constructs a [AndroidWebMessageListener].
  AndroidWebMessageListener(PlatformWebMessageListenerCreationParams params)
    : super.implementation(
        params is AndroidWebMessageListenerCreationParams
            ? params
            : AndroidWebMessageListenerCreationParams.fromPlatformWebMessageListenerCreationParams(
                params,
              ),
      ) {
    assert(
      !_androidParams.allowedOriginRules.contains(""),
      "allowedOriginRules cannot contain empty strings",
    );
    _hostApi = pigeon.WebMessageListenerHostApi(messageChannelSuffix: _id);
    pigeon.WebMessageListenerFlutterApi.setUp(
      _WebMessageListenerEvents(this),
      messageChannelSuffix: _id,
    );
  }

  static final AndroidWebMessageListener _staticValue =
      AndroidWebMessageListener(
        AndroidWebMessageListenerCreationParams(
          jsObjectName: '',
          allowedOriginRules: {"*"},
        ),
      );

  /// Provide static access.
  factory AndroidWebMessageListener.static() {
    return _staticValue;
  }

  ///Message Listener ID used internally.
  final String _id = IdGenerator.generate();

  AndroidJavaScriptReplyProxy? _replyProxy;

  AndroidWebMessageListenerCreationParams get _androidParams =>
      params as AndroidWebMessageListenerCreationParams;

  void _onPostMessage(
    pigeon.WebMessageListenerMessage? apiMessage,
    String? sourceOriginValue,
    bool isMainFrame,
  ) {
    _replyProxy ??= AndroidJavaScriptReplyProxy(
      PlatformJavaScriptReplyProxyCreationParams(webMessageListener: this),
    );
    if (onPostMessage != null) {
      WebMessage? message = apiMessage != null
          ? WebMessage(
              data: apiMessage.arrayBuffer ?? apiMessage.data,
              type: WebMessageType.fromNativeValue(apiMessage.type)!,
            )
          : null;
      WebUri? sourceOrigin = sourceOriginValue != null
          ? WebUri(sourceOriginValue)
          : null;
      onPostMessage!(message, sourceOrigin, isMainFrame, _replyProxy!);
    }
  }

  @override
  void dispose() {
    if (_hostApi != null) {
      pigeon.WebMessageListenerFlutterApi.setUp(
        null,
        messageChannelSuffix: _id,
      );
    }
    _hostApi = null;
  }

  @override
  Map<String, dynamic> toMap() {
    return {
      "id": _id,
      "jsObjectName": params.jsObjectName,
      "allowedOriginRules": _androidParams.allowedOriginRules.toList(),
    };
  }

  @override
  Map<String, dynamic> toJson() {
    return toMap();
  }

  @override
  String toString() {
    return 'AndroidWebMessageListener{id: $_id, jsObjectName: ${params.jsObjectName}, allowedOriginRules: ${params.allowedOriginRules}, replyProxy: $_replyProxy}';
  }
}

/// Object specifying creation parameters for creating a [AndroidJavaScriptReplyProxy].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformJavaScriptReplyProxyCreationParams] for
/// more information.
@immutable
class AndroidJavaScriptReplyProxyCreationParams
    extends PlatformJavaScriptReplyProxyCreationParams {
  /// Creates a new [AndroidJavaScriptReplyProxyCreationParams] instance.
  const AndroidJavaScriptReplyProxyCreationParams({
    required super.webMessageListener,
  });

  /// Creates a [AndroidJavaScriptReplyProxyCreationParams] instance based on [PlatformJavaScriptReplyProxyCreationParams].
  factory AndroidJavaScriptReplyProxyCreationParams.fromPlatformJavaScriptReplyProxyCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformJavaScriptReplyProxyCreationParams params,
  ) {
    return AndroidJavaScriptReplyProxyCreationParams(
      webMessageListener: params.webMessageListener,
    );
  }
}

///{@macro flutter_inappwebview_platform_interface.JavaScriptReplyProxy}
class AndroidJavaScriptReplyProxy extends PlatformJavaScriptReplyProxy {
  /// Constructs a [AndroidWebMessageListener].
  AndroidJavaScriptReplyProxy(PlatformJavaScriptReplyProxyCreationParams params)
    : super.implementation(
        params is AndroidJavaScriptReplyProxyCreationParams
            ? params
            : AndroidJavaScriptReplyProxyCreationParams.fromPlatformJavaScriptReplyProxyCreationParams(
                params,
              ),
      );

  AndroidWebMessageListener get _androidWebMessageListener =>
      params.webMessageListener as AndroidWebMessageListener;

  @override
  Future<void> postMessage(WebMessage message) async {
    final data = message.data;
    await _androidWebMessageListener._hostApi?.postMessage(
      pigeon.WebMessageListenerMessage(
        data: data is Uint8List ? null : data?.toString(),
        arrayBuffer: data is Uint8List ? data : null,
        type: message.type.toNativeValue()!,
      ),
    );
  }

  @override
  String toString() {
    return 'AndroidJavaScriptReplyProxy{}';
  }
}

class _WebMessageListenerEvents implements pigeon.WebMessageListenerFlutterApi {
  _WebMessageListenerEvents(this._listener);

  final AndroidWebMessageListener _listener;

  @override
  void onPostMessage(
    pigeon.WebMessageListenerMessage? message,
    String? sourceOrigin,
    bool isMainFrame,
  ) {
    _listener._onPostMessage(message, sourceOrigin, isMainFrame);
  }
}
