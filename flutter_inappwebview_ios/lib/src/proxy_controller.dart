import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

/// Object specifying creation parameters for creating a [IOSProxyController].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformProxyControllerCreationParams] for
/// more information.
@immutable
class IOSProxyControllerCreationParams extends PlatformProxyControllerCreationParams {
  /// Creates a new [IOSProxyControllerCreationParams] instance.
  const IOSProxyControllerCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformProxyControllerCreationParams params,
  ) : super();

  /// Creates a [IOSProxyControllerCreationParams] instance based on [PlatformProxyControllerCreationParams].
  factory IOSProxyControllerCreationParams.fromPlatformProxyControllerCreationParams(
    PlatformProxyControllerCreationParams params,
  ) {
    return IOSProxyControllerCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformProxyController}
class IOSProxyController extends PlatformProxyController implements Disposable {
  /// Creates a new [IOSProxyController].
  IOSProxyController(PlatformProxyControllerCreationParams params)
    : super.implementation(
        params is IOSProxyControllerCreationParams
            ? params
            : IOSProxyControllerCreationParams.fromPlatformProxyControllerCreationParams(params),
      );

  static final _hostApi = pigeon.ProxyControllerHostApi();

  static IOSProxyController? _instance;

  ///Gets the [IOSProxyController] shared instance.
  static IOSProxyController instance() {
    return (_instance != null) ? _instance! : _init();
  }

  static IOSProxyController _init() {
    _instance = IOSProxyController(
      const IOSProxyControllerCreationParams(PlatformProxyControllerCreationParams()),
    );
    return _instance!;
  }

  static final IOSProxyController _staticValue = IOSProxyController(
    const IOSProxyControllerCreationParams(PlatformProxyControllerCreationParams()),
  );

  /// Provide static access.
  factory IOSProxyController.static() {
    return _staticValue;
  }

  @override
  Future<void> setProxyOverride({required ProxySettings settings}) async =>
      _hostApi.setProxyOverride(settings.proxyRules.map(_encodeRule).toList());

  @override
  Future<void> clearProxyOverride() => _hostApi.clearProxyOverride();

  static pigeon.ProxyOverrideRule _encodeRule(ProxyRule rule) {
    final fields = rule.toMap();
    return pigeon.ProxyOverrideRule(
      url: fields['url'] as String,
      allowFailover: fields['allowFailover'] as bool?,
      excludedDomains: (fields['excludedDomains'] as List<Object?>?)?.cast<String>(),
      matchDomains: (fields['matchDomains'] as List<Object?>?)?.cast<String>(),
      username: fields['username'] as String?,
      password: fields['password'] as String?,
      relayHop1: _encodeRelayHop(fields['relayHop1'] as Map<Object?, Object?>?),
      relayHop2: _encodeRelayHop(fields['relayHop2'] as Map<Object?, Object?>?),
    );
  }

  static pigeon.ProxyOverrideRelayHop? _encodeRelayHop(Map<Object?, Object?>? fields) {
    final http3 = fields?['http3RelayEndpoint'] as String?;
    final http2 = fields?['http2RelayEndpoint'] as String?;
    if (http3 == null && http2 == null) return null;
    return pigeon.ProxyOverrideRelayHop(
      http3RelayEndpoint: http3,
      http2RelayEndpoint: http2,
      additionalHTTPHeaders: (fields?['additionalHTTPHeaders'] as Map<Object?, Object?>?)
          ?.cast<String, String>(),
    );
  }

  @override
  void dispose() {
    // The host API is shared by the plugin.
  }
}
