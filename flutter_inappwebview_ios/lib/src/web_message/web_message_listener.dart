import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_ios/src/web_message/web_message_codec.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

/// Object specifying creation parameters for creating a [IOSWebMessageListener].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformWebMessageListenerCreationParams] for
/// more information.
@immutable
class IOSWebMessageListenerCreationParams extends PlatformWebMessageListenerCreationParams {
  /// Creates a new [IOSWebMessageListenerCreationParams] instance.
  const IOSWebMessageListenerCreationParams({
    required Set<String> allowedOriginRules,
    required super.jsObjectName,
    super.onPostMessage,
  }) : super(allowedOriginRules: allowedOriginRules);

  /// Creates a [IOSWebMessageListenerCreationParams] instance based on [PlatformWebMessageListenerCreationParams].
  factory IOSWebMessageListenerCreationParams.fromPlatformWebMessageListenerCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformWebMessageListenerCreationParams params,
  ) {
    return IOSWebMessageListenerCreationParams(
      allowedOriginRules: params.allowedOriginRules ?? {"*"},
      jsObjectName: params.jsObjectName,
      onPostMessage: params.onPostMessage,
    );
  }

  @override
  Set<String> get allowedOriginRules => super.allowedOriginRules!;

  @override
  String toString() {
    return 'IOSWebMessageListenerCreationParams{jsObjectName: $jsObjectName, allowedOriginRules: $allowedOriginRules, onPostMessage: $onPostMessage}';
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformWebMessageListener}
class IOSWebMessageListener extends PlatformWebMessageListener {
  /// Constructs a [IOSWebMessageListener].
  IOSWebMessageListener(PlatformWebMessageListenerCreationParams params)
    : super.implementation(
        params is IOSWebMessageListenerCreationParams
            ? params
            : IOSWebMessageListenerCreationParams.fromPlatformWebMessageListenerCreationParams(params),
      ) {
    assert(!_iosParams.allowedOriginRules.contains(""), "allowedOriginRules cannot contain empty strings");
  }

  static final IOSWebMessageListener _staticValue = IOSWebMessageListener(
    const IOSWebMessageListenerCreationParams(jsObjectName: '', allowedOriginRules: {"*"}),
  );

  /// Provide static access.
  factory IOSWebMessageListener.static() {
    return _staticValue;
  }

  ///Message Listener ID used internally.
  final String _id = IdGenerator.generate();

  _ListenerBinding? _binding;

  IOSWebMessageListenerCreationParams get _iosParams => params as IOSWebMessageListenerCreationParams;

  @override
  void dispose() {
    _binding?.dispose();
    _binding = null;
  }

  @override
  Map<String, dynamic> toMap() {
    return {
      "id": _id,
      "jsObjectName": params.jsObjectName,
      "allowedOriginRules": _iosParams.allowedOriginRules.toList(),
    };
  }

  @override
  Map<String, dynamic> toJson() {
    return toMap();
  }

  @override
  String toString() {
    return 'IOSWebMessageListener{id: $_id, jsObjectName: ${params.jsObjectName}, allowedOriginRules: ${params.allowedOriginRules}}';
  }
}

extension InternalWebMessageListener on IOSWebMessageListener {
  Future<void> register(pigeon.WebMessageHostApi host, BinaryMessenger messenger) async {
    if (_binding != null) {
      throw StateError('This web message listener is already registered.');
    }
    final binding = _ListenerBinding(this, messenger);
    _binding = binding;
    try {
      await host.addWebMessageListener(
        pigeon.WebMessageListenerRegistration(
          id: _id,
          jsObjectName: params.jsObjectName,
          allowedOriginRules: _iosParams.allowedOriginRules.toList(),
        ),
      );
    } catch (_) {
      if (identical(_binding, binding)) dispose();
      rethrow;
    }
  }
}

class _ListenerBinding extends pigeon.WebMessageListenerFlutterApi {
  _ListenerBinding(this.listener, this._messenger)
    : api = pigeon.WebMessageListenerHostApi(
        binaryMessenger: _messenger,
        messageChannelSuffix: listener._id,
      ) {
    pigeon.WebMessageListenerFlutterApi.setUp(
      this,
      binaryMessenger: _messenger,
      messageChannelSuffix: listener._id,
    );
  }

  final IOSWebMessageListener listener;
  final BinaryMessenger _messenger;
  final pigeon.WebMessageListenerHostApi api;

  @override
  Future<void> onPostMessage(
    pigeon.WebMessagePayload payload,
    String? sourceOrigin,
    bool isMainFrame,
    String replyTarget,
  ) async {
    if (!identical(listener._binding, this)) return;
    listener.onPostMessage?.call(
      decodeWebMessagePayload(payload),
      sourceOrigin == null ? null : WebUri(sourceOrigin),
      isMainFrame,
      IOSJavaScriptReplyProxy._forReply(this, replyTarget),
    );
  }

  void dispose() {
    pigeon.WebMessageListenerFlutterApi.setUp(
      null,
      binaryMessenger: _messenger,
      messageChannelSuffix: listener._id,
    );
  }
}

/// Object specifying creation parameters for creating a [IOSJavaScriptReplyProxy].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformJavaScriptReplyProxyCreationParams] for
/// more information.
@immutable
class IOSJavaScriptReplyProxyCreationParams extends PlatformJavaScriptReplyProxyCreationParams {
  /// Creates a new [IOSJavaScriptReplyProxyCreationParams] instance.
  const IOSJavaScriptReplyProxyCreationParams({required super.webMessageListener});

  /// Creates a [IOSJavaScriptReplyProxyCreationParams] instance based on [PlatformJavaScriptReplyProxyCreationParams].
  factory IOSJavaScriptReplyProxyCreationParams.fromPlatformJavaScriptReplyProxyCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformJavaScriptReplyProxyCreationParams params,
  ) {
    return IOSJavaScriptReplyProxyCreationParams(webMessageListener: params.webMessageListener);
  }
}

///{@macro flutter_inappwebview_platform_interface.JavaScriptReplyProxy}
class IOSJavaScriptReplyProxy extends PlatformJavaScriptReplyProxy {
  /// Constructs a [IOSJavaScriptReplyProxy].
  IOSJavaScriptReplyProxy(PlatformJavaScriptReplyProxyCreationParams params)
    : _originalBinding = null,
      _replyTarget = null,
      super.implementation(
        params is IOSJavaScriptReplyProxyCreationParams
            ? params
            : IOSJavaScriptReplyProxyCreationParams.fromPlatformJavaScriptReplyProxyCreationParams(params),
      );

  IOSJavaScriptReplyProxy._forReply(_ListenerBinding binding, String replyTarget)
    : _originalBinding = binding,
      _replyTarget = replyTarget,
      super.implementation(IOSJavaScriptReplyProxyCreationParams(webMessageListener: binding.listener));

  final _ListenerBinding? _originalBinding;
  final String? _replyTarget;

  IOSWebMessageListener get _iosWebMessageListener => params.webMessageListener as IOSWebMessageListener;

  @override
  Future<void> postMessage(WebMessage message) async {
    final binding = _iosWebMessageListener._binding;
    if (binding == null || (_originalBinding != null && !identical(_originalBinding, binding))) {
      throw StateError('This JavaScript reply proxy is no longer registered.');
    }
    await binding.api.postReply(_replyTarget, encodeWebMessagePayload(message));
  }

  @override
  String toString() {
    return 'IOSJavaScriptReplyProxy{}';
  }
}
