import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

/// Object specifying creation parameters for creating a [IOSWebAuthenticationSession].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformWebAuthenticationSessionCreationParams] for
/// more information.
class IOSWebAuthenticationSessionCreationParams extends PlatformWebAuthenticationSessionCreationParams {
  /// Creates a new [IOSWebAuthenticationSessionCreationParams] instance.
  const IOSWebAuthenticationSessionCreationParams();

  /// Creates a [IOSWebAuthenticationSessionCreationParams] instance based on [PlatformWebAuthenticationSessionCreationParams].
  factory IOSWebAuthenticationSessionCreationParams.fromPlatformWebAuthenticationSessionCreationParams(
    // Recommended placeholder to prevent being broken by platform interface.
    // ignore: avoid_unused_constructor_parameters
    PlatformWebAuthenticationSessionCreationParams params,
  ) {
    return const IOSWebAuthenticationSessionCreationParams();
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformWebAuthenticationSession}
class IOSWebAuthenticationSession extends PlatformWebAuthenticationSession {
  /// Constructs a [IOSWebAuthenticationSession].
  IOSWebAuthenticationSession(PlatformWebAuthenticationSessionCreationParams params)
    : super.implementation(
        params is IOSWebAuthenticationSessionCreationParams
            ? params
            : IOSWebAuthenticationSessionCreationParams.fromPlatformWebAuthenticationSessionCreationParams(
                params,
              ),
      );

  static final IOSWebAuthenticationSession _staticValue = IOSWebAuthenticationSession(
    const IOSWebAuthenticationSessionCreationParams(),
  );

  /// Provide static access.
  factory IOSWebAuthenticationSession.static() {
    return _staticValue;
  }

  @override
  final String id = IdGenerator.generate();

  @override
  late final WebUri url;

  @override
  late final String? callbackURLScheme;

  @override
  late final WebAuthenticationSessionSettings? initialSettings;

  @override
  late final WebAuthenticationSessionCompletionHandler onComplete;

  static final _managerApi = pigeon.WebAuthenticationSessionManagerHostApi();

  String get _channelName => 'com.pichillilorenzo/flutter_webauthenticationsession_$id';

  pigeon.WebAuthenticationSessionHostApi? _hostApi;
  Future<void>? _pendingDispose;

  pigeon.WebAuthenticationSessionHostApi? get _activeApi => _pendingDispose == null ? _hostApi : null;

  @override
  Future<IOSWebAuthenticationSession> create({
    required WebUri url,
    String? callbackURLScheme,
    WebAuthenticationSessionCompletionHandler onComplete,
    WebAuthenticationSessionSettings? initialSettings,
  }) async {
    if (!const ['http', 'https'].contains(url.scheme) || url.host.isEmpty) {
      throw ArgumentError('The authentication session requires an HTTP or HTTPS URL.', 'url');
    }
    final settings = initialSettings ?? WebAuthenticationSessionSettings();
    final session = IOSWebAuthenticationSession._create(
      url: url,
      callbackURLScheme: callbackURLScheme,
      onComplete: onComplete,
      initialSettings: settings,
    );
    final request = pigeon.WebAuthenticationSessionRequest(
      id: session.id,
      url: url.toString(),
      callbackUrlScheme: callbackURLScheme,
      prefersEphemeralWebBrowserSession: settings.prefersEphemeralWebBrowserSession ?? false,
    );
    try {
      session._registerChannels();
      await _managerApi.create(request);
      return session;
    } catch (_) {
      session._unregisterChannels();
      rethrow;
    }
  }

  IOSWebAuthenticationSession._create({
    required this.url,
    required this.callbackURLScheme,
    required this.onComplete,
    required this.initialSettings,
  }) : super.implementation(const IOSWebAuthenticationSessionCreationParams());

  void _registerChannels() {
    _hostApi = pigeon.WebAuthenticationSessionHostApi(messageChannelSuffix: _channelName);
    pigeon.WebAuthenticationSessionFlutterApi.setUp(
      _WebAuthenticationSessionEvents(_onComplete),
      messageChannelSuffix: _channelName,
    );
  }

  void _unregisterChannels() {
    _hostApi = null;
    pigeon.WebAuthenticationSessionFlutterApi.setUp(null, messageChannelSuffix: _channelName);
  }

  Future<void> _onComplete(String? callbackUrl, int? errorCode) async {
    if (_hostApi == null) return;
    debugLog(
      className: runtimeType.toString(),
      debugLoggingSettings: PlatformWebAuthenticationSession.debugLoggingSettings,
      id: id,
      method: 'onComplete',
      args: {'hasCallbackUrl': callbackUrl != null, 'errorCode': errorCode},
    );
    await onComplete?.call(
      callbackUrl == null ? null : WebUri(callbackUrl),
      WebAuthenticationSessionError.fromNativeValue(errorCode),
    );
  }

  @override
  Future<bool> canStart() async => await _activeApi?.canStart() ?? false;

  @override
  Future<bool> start() async => await _activeApi?.start() ?? false;

  @override
  Future<void> cancel() async => await _activeApi?.cancel();

  @override
  Future<void> dispose() {
    final api = _hostApi;
    if (api == null) return Future<void>.value();
    return _pendingDispose ??= _dispose(api).whenComplete(() => _pendingDispose = null);
  }

  Future<void> _dispose(pigeon.WebAuthenticationSessionHostApi api) async {
    await api.dispose();
    _unregisterChannels();
  }

  @override
  Future<bool> isAvailable() => _managerApi.isAvailable();
}

class _WebAuthenticationSessionEvents implements pigeon.WebAuthenticationSessionFlutterApi {
  _WebAuthenticationSessionEvents(this._onComplete);

  final Future<void> Function(String? callbackUrl, int? errorCode) _onComplete;

  @override
  Future<void> onComplete(String? callbackUrl, int? errorCode) => _onComplete(callbackUrl, errorCode);
}
