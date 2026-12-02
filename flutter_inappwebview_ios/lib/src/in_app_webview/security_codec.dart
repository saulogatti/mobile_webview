import 'package:flutter_inappwebview_ios/src/in_app_webview/navigation_codec.dart';
import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

PermissionRequest decodePermissionRequest(pigeon.WebViewPermissionRequest request) => PermissionRequest(
  origin: WebUri(request.origin),
  frame: decodeNavigationFrame(request.frame),
  resources: [
    for (final resource in request.resources)
      switch (resource) {
        pigeon.WebViewPermissionResource.camera => PermissionResourceType.CAMERA,
        pigeon.WebViewPermissionResource.microphone => PermissionResourceType.MICROPHONE,
        pigeon.WebViewPermissionResource.cameraAndMicrophone => PermissionResourceType.CAMERA_AND_MICROPHONE,
        pigeon.WebViewPermissionResource.deviceOrientationAndMotion =>
          PermissionResourceType.DEVICE_ORIENTATION_AND_MOTION,
      },
  ],
);

URLProtectionSpace decodeProtectionSpace(pigeon.WebViewProtectionSpace space) =>
    URLProtectionSpace.fromMap(_protectionSpaceMap(space))!;

URLCredential decodeAuthCredential(pigeon.WebViewAuthCredential credential) =>
    URLCredential.fromMap(_credentialMap(credential))!;

HttpAuthenticationChallenge decodeHttpAuthenticationChallenge(
  pigeon.WebViewAuthenticationChallenge challenge,
) => HttpAuthenticationChallenge.fromMap({
  'protectionSpace': _protectionSpaceMap(challenge.protectionSpace),
  'previousFailureCount': challenge.previousFailureCount,
  'failureResponse': _failureResponseMap(challenge.failureResponse),
  'error': challenge.error,
  'proposedCredential': _credentialMap(challenge.proposedCredential),
})!;

Map<String, Object?> _protectionSpaceMap(pigeon.WebViewProtectionSpace space) => {
  'host': space.host,
  'port': space.port,
  'protocol': space.protocolName,
  'realm': space.realm,
  'authenticationMethod': space.authenticationMethod,
  'receivesCredentialSecurely': space.receivesCredentialSecurely,
  'proxyType': space.proxyType,
  'distinguishedNames': space.distinguishedNames,
  'sslCertificate': space.certificate == null
      ? null
      : <String, Object?>{'x509Certificate': space.certificate},
  'sslError': space.sslErrorCode == null && space.sslErrorMessage == null
      ? null
      : <String, Object?>{'code': space.sslErrorCode, 'message': space.sslErrorMessage},
};

Map<String, Object?>? _failureResponseMap(pigeon.WebViewAuthFailureResponse? response) => response == null
    ? null
    : {
        'url': response.url,
        'mimeType': response.mimeType,
        'suggestedFilename': response.suggestedFilename,
        'textEncodingName': response.textEncodingName,
        'expectedContentLength': response.expectedContentLength,
        'headers': response.headers,
        'statusCode': response.statusCode,
      };

Map<String, Object?>? _credentialMap(pigeon.WebViewAuthCredential? credential) => credential == null
    ? null
    : {
        'username': credential.username,
        'password': credential.password,
        'certificates': credential.certificates,
        'persistence': credential.persistence,
      };
