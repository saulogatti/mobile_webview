// Modified by Saulo Gatti in 2026: changed from the original
// flutter_inappwebview source (Apache-2.0). See NOTICE.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import 'pigeon/http_auth_credential_database_api.g.dart' as pigeon;

/// Object specifying creation parameters for creating a [AndroidHttpAuthCredentialDatabase].
///
/// When adding additional fields make sure they can be null or have a default
/// value to avoid breaking changes. See [PlatformHttpAuthCredentialDatabaseCreationParams] for
/// more information.
@immutable
class AndroidHttpAuthCredentialDatabaseCreationParams
    extends PlatformHttpAuthCredentialDatabaseCreationParams {
  /// Creates a new [AndroidHttpAuthCredentialDatabaseCreationParams] instance.
  const AndroidHttpAuthCredentialDatabaseCreationParams(
    // This parameter prevents breaking changes later.
    // ignore: avoid_unused_constructor_parameters
    PlatformHttpAuthCredentialDatabaseCreationParams params,
  ) : super();

  /// Creates a [AndroidHttpAuthCredentialDatabaseCreationParams] instance based on [PlatformHttpAuthCredentialDatabaseCreationParams].
  factory AndroidHttpAuthCredentialDatabaseCreationParams.fromPlatformHttpAuthCredentialDatabaseCreationParams(
    PlatformHttpAuthCredentialDatabaseCreationParams params,
  ) {
    return AndroidHttpAuthCredentialDatabaseCreationParams(params);
  }
}

///{@macro flutter_inappwebview_platform_interface.PlatformHttpAuthCredentialDatabase}
class AndroidHttpAuthCredentialDatabase
    extends PlatformHttpAuthCredentialDatabase
    implements Disposable {
  /// Creates a new [AndroidHttpAuthCredentialDatabase].
  AndroidHttpAuthCredentialDatabase(
    PlatformHttpAuthCredentialDatabaseCreationParams params,
  ) : super.implementation(
        params is AndroidHttpAuthCredentialDatabaseCreationParams
            ? params
            : AndroidHttpAuthCredentialDatabaseCreationParams.fromPlatformHttpAuthCredentialDatabaseCreationParams(
                params,
              ),
      );

  static final pigeon.HttpAuthCredentialDatabaseHostApi _hostApi =
      pigeon.HttpAuthCredentialDatabaseHostApi();

  static AndroidHttpAuthCredentialDatabase? _instance;

  ///Gets the database shared instance.
  static AndroidHttpAuthCredentialDatabase instance() {
    return (_instance != null) ? _instance! : _init();
  }

  static AndroidHttpAuthCredentialDatabase _init() {
    _instance = AndroidHttpAuthCredentialDatabase(
      AndroidHttpAuthCredentialDatabaseCreationParams(
        const PlatformHttpAuthCredentialDatabaseCreationParams(),
      ),
    );
    return _instance!;
  }

  static final AndroidHttpAuthCredentialDatabase _staticValue =
      AndroidHttpAuthCredentialDatabase(
        AndroidHttpAuthCredentialDatabaseCreationParams(
          const PlatformHttpAuthCredentialDatabaseCreationParams(),
        ),
      );

  factory AndroidHttpAuthCredentialDatabase.static() {
    return _staticValue;
  }

  static pigeon.HttpAuthProtectionSpace _toApiSpace(URLProtectionSpace space) =>
      pigeon.HttpAuthProtectionSpace(
        host: space.host,
        protocol: space.protocol,
        realm: space.realm,
        port: space.port,
      );

  static URLProtectionSpace _fromApiSpace(pigeon.HttpAuthProtectionSpace s) =>
      URLProtectionSpace(
        host: s.host,
        protocol: s.protocol,
        realm: s.realm,
        port: s.port,
      );

  static URLCredential _fromApiCredential(pigeon.HttpAuthCredential c) =>
      URLCredential(username: c.username, password: c.password);

  @override
  Future<List<URLProtectionSpaceHttpAuthCredentials>>
  getAllAuthCredentials() async {
    final groups = await _hostApi.getAllAuthCredentials();
    return [
      for (final group in groups)
        URLProtectionSpaceHttpAuthCredentials(
          protectionSpace: _fromApiSpace(group.protectionSpace),
          credentials: group.credentials.map(_fromApiCredential).toList(),
        ),
    ];
  }

  @override
  Future<List<URLCredential>> getHttpAuthCredentials({
    required URLProtectionSpace protectionSpace,
  }) async {
    final credentials = await _hostApi.getHttpAuthCredentials(
      _toApiSpace(protectionSpace),
    );
    return credentials.map(_fromApiCredential).toList();
  }

  @override
  Future<void> setHttpAuthCredential({
    required URLProtectionSpace protectionSpace,
    required URLCredential credential,
  }) => _hostApi.setHttpAuthCredential(
    _toApiSpace(protectionSpace),
    credential.username,
    credential.password,
  );

  @override
  Future<void> removeHttpAuthCredential({
    required URLProtectionSpace protectionSpace,
    required URLCredential credential,
  }) => _hostApi.removeHttpAuthCredential(
    _toApiSpace(protectionSpace),
    credential.username,
    credential.password,
  );

  @override
  Future<void> removeHttpAuthCredentials({
    required URLProtectionSpace protectionSpace,
  }) => _hostApi.removeHttpAuthCredentials(_toApiSpace(protectionSpace));

  @override
  Future<void> clearAllAuthCredentials() => _hostApi.clearAllAuthCredentials();

  @override
  void dispose() {
    // The host API is shared by the plugin.
  }
}
