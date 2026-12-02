import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/http_auth_credential_database_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/HttpAuthCredentialDatabaseApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// Protection space (`URLProtectionSpace`) as stored by the credential
/// database. Only these four fields are persisted on Android.
class HttpAuthProtectionSpace {
  HttpAuthProtectionSpace({
    required this.host,
    this.protocol,
    this.realm,
    this.port,
  });

  String host;
  String? protocol;
  String? realm;
  int? port;
}

/// A stored credential (`URLCredential`).
class HttpAuthCredential {
  HttpAuthCredential({this.username, this.password});

  String? username;
  String? password;
}

/// A protection space and its credentials.
class HttpAuthCredentialGroup {
  HttpAuthCredentialGroup({
    required this.protectionSpace,
    required this.credentials,
  });

  HttpAuthProtectionSpace protectionSpace;
  List<HttpAuthCredential> credentials;
}

/// Singleton manager. Only registered on Android 8.0 (API 26) and newer.
@HostApi()
abstract class HttpAuthCredentialDatabaseHostApi {
  List<HttpAuthCredentialGroup> getAllAuthCredentials();

  List<HttpAuthCredential> getHttpAuthCredentials(
    HttpAuthProtectionSpace protectionSpace,
  );

  void setHttpAuthCredential(
    HttpAuthProtectionSpace protectionSpace,
    String? username,
    String? password,
  );

  void removeHttpAuthCredential(
    HttpAuthProtectionSpace protectionSpace,
    String? username,
    String? password,
  );

  void removeHttpAuthCredentials(HttpAuthProtectionSpace protectionSpace);

  void clearAllAuthCredentials();
}
