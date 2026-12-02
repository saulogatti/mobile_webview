import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_ios/src/in_app_webview/security_codec.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

/// Object specifying creation parameters for creating a [IOSHttpAuthCredentialDatabase].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformHttpAuthCredentialDatabaseCreationParams] for
/// more information.
@immutable
class IOSHttpAuthCredentialDatabaseCreationParams extends PlatformHttpAuthCredentialDatabaseCreationParams {
  /// Creates a new [IOSHttpAuthCredentialDatabaseCreationParams] instance.
  const IOSHttpAuthCredentialDatabaseCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformHttpAuthCredentialDatabaseCreationParams params,
  ) : super();

  /// Creates a [IOSHttpAuthCredentialDatabaseCreationParams] instance based on [PlatformHttpAuthCredentialDatabaseCreationParams].
  factory IOSHttpAuthCredentialDatabaseCreationParams.fromPlatformHttpAuthCredentialDatabaseCreationParams(
    PlatformHttpAuthCredentialDatabaseCreationParams params,
  ) {
    return IOSHttpAuthCredentialDatabaseCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformHttpAuthCredentialDatabase}
class IOSHttpAuthCredentialDatabase extends PlatformHttpAuthCredentialDatabase implements Disposable {
  /// Creates a new [IOSHttpAuthCredentialDatabase].
  IOSHttpAuthCredentialDatabase(PlatformHttpAuthCredentialDatabaseCreationParams params)
    : super.implementation(
        params is IOSHttpAuthCredentialDatabaseCreationParams
            ? params
            : IOSHttpAuthCredentialDatabaseCreationParams.fromPlatformHttpAuthCredentialDatabaseCreationParams(
                params,
              ),
      );

  static final _hostApi = pigeon.HttpAuthCredentialDatabaseHostApi();

  static IOSHttpAuthCredentialDatabase? _instance;

  ///Gets the database shared instance.
  static IOSHttpAuthCredentialDatabase instance() {
    return (_instance != null) ? _instance! : _init();
  }

  static IOSHttpAuthCredentialDatabase _init() {
    _instance = IOSHttpAuthCredentialDatabase(
      const IOSHttpAuthCredentialDatabaseCreationParams(PlatformHttpAuthCredentialDatabaseCreationParams()),
    );
    return _instance!;
  }

  static final IOSHttpAuthCredentialDatabase _staticValue = IOSHttpAuthCredentialDatabase(
    const IOSHttpAuthCredentialDatabaseCreationParams(PlatformHttpAuthCredentialDatabaseCreationParams()),
  );

  factory IOSHttpAuthCredentialDatabase.static() {
    return _staticValue;
  }

  @override
  Future<List<URLProtectionSpaceHttpAuthCredentials>> getAllAuthCredentials() async {
    final groups = await _hostApi.getAllAuthCredentials();
    return [
      for (final group in groups)
        URLProtectionSpaceHttpAuthCredentials(
          protectionSpace: decodeProtectionSpace(group.protectionSpace),
          credentials: group.credentials.map(decodeAuthCredential).toList(),
        ),
    ];
  }

  @override
  Future<List<URLCredential>> getHttpAuthCredentials({required URLProtectionSpace protectionSpace}) async {
    final credentials = await _hostApi.getHttpAuthCredentials(_spaceKey(protectionSpace));
    return credentials.map(decodeAuthCredential).toList();
  }

  @override
  Future<void> setHttpAuthCredential({
    required URLProtectionSpace protectionSpace,
    required URLCredential credential,
  }) async {
    final (username, password) = _passwordCredential(credential);
    await _hostApi.setHttpAuthCredential(_spaceKey(protectionSpace), username, password);
  }

  @override
  Future<void> removeHttpAuthCredential({
    required URLProtectionSpace protectionSpace,
    required URLCredential credential,
  }) async {
    final (username, password) = _passwordCredential(credential);
    await _hostApi.removeHttpAuthCredential(_spaceKey(protectionSpace), username, password);
  }

  @override
  Future<void> removeHttpAuthCredentials({required URLProtectionSpace protectionSpace}) =>
      _hostApi.removeHttpAuthCredentials(_spaceKey(protectionSpace));

  @override
  Future<void> clearAllAuthCredentials() => _hostApi.clearAllAuthCredentials();

  static pigeon.HttpAuthProtectionSpaceKey _spaceKey(URLProtectionSpace space) =>
      pigeon.HttpAuthProtectionSpaceKey(
        host: space.host,
        port: space.port ?? 0,
        protocolName: space.protocol,
        realm: space.realm,
      );

  static (String, String) _passwordCredential(URLCredential credential) {
    final username = credential.username;
    final password = credential.password;
    if (username == null || password == null) {
      throw ArgumentError('HTTP authentication requires a username and password.');
    }
    return (username, password);
  }

  @override
  void dispose() {
    // The host API is shared by the plugin.
  }
}
