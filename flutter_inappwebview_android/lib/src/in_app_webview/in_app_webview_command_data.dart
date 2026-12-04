import 'dart:typed_data';

import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

import '../pigeon/in_app_webview_api.g.dart' as pigeon;

// Conversions between the platform interface types and the typed payloads of
// `InAppWebViewHostApi`. Every field that the old `toMap`/`fromMap` carried is
// copied, and the enums travel as their native values, like before.

/// A [ContentWorld] as sent to Java.
pigeon.AndroidContentWorld contentWorldToApi(ContentWorld contentWorld) {
  return pigeon.AndroidContentWorld(name: contentWorld.name);
}

/// A [UserScript] as sent to Java.
pigeon.AndroidUserScript userScriptToApi(UserScript userScript) {
  return pigeon.AndroidUserScript(
    groupName: userScript.groupName,
    source: userScript.source,
    injectionTime: userScript.injectionTime.toNativeValue()!,
    contentWorld: contentWorldToApi(userScript.contentWorld),
    allowedOriginRules: userScript.allowedOriginRules.toList(),
    forMainFrameOnly: userScript.forMainFrameOnly,
  );
}

/// [ScriptHtmlTagAttributes] as sent to Java (`onLoad` and `onError` stay in
/// Dart).
pigeon.AndroidScriptHtmlTagAttributes scriptHtmlTagAttributesToApi(
  ScriptHtmlTagAttributes attributes,
) {
  return pigeon.AndroidScriptHtmlTagAttributes(
    async: attributes.async,
    crossOrigin: attributes.crossOrigin?.toNativeValue(),
    defer: attributes.defer,
    id: attributes.id,
    integrity: attributes.integrity,
    noModule: attributes.noModule,
    nonce: attributes.nonce,
    referrerPolicy: attributes.referrerPolicy?.toNativeValue(),
    type: attributes.type,
  );
}

/// [CSSLinkHtmlTagAttributes] as sent to Java.
pigeon.AndroidCSSLinkHtmlTagAttributes cssLinkHtmlTagAttributesToApi(
  CSSLinkHtmlTagAttributes attributes,
) {
  return pigeon.AndroidCSSLinkHtmlTagAttributes(
    alternate: attributes.alternate,
    crossOrigin: attributes.crossOrigin?.toNativeValue(),
    disabled: attributes.disabled,
    id: attributes.id,
    integrity: attributes.integrity,
    media: attributes.media,
    referrerPolicy: attributes.referrerPolicy?.toNativeValue(),
    title: attributes.title,
  );
}

/// The reply of `getCopyBackForwardList` as a [WebHistory].
WebHistory webHistoryFromApi(pigeon.AndroidWebHistory history) {
  return WebHistory(
    currentIndex: history.currentIndex,
    list: history.list
        ?.map(
          (item) => WebHistoryItem(
            index: item.index,
            offset: item.offset,
            originalUrl: item.originalUrl != null
                ? WebUri(item.originalUrl!)
                : null,
            title: item.title,
            url: item.url != null ? WebUri(item.url!) : null,
          ),
        )
        .toList(),
  );
}

Map<String, dynamic>? _dNameToMap(pigeon.AndroidSslCertificateDName? dName) {
  if (dName == null) {
    return null;
  }
  return {
    'CName': dName.cName,
    'DName': dName.dName,
    'OName': dName.oName,
    'UName': dName.uName,
  };
}

Map<String, dynamic>? _sslCertificateToMap(
  pigeon.AndroidSslCertificate? certificate,
) {
  if (certificate == null) {
    return null;
  }
  return {
    'issuedBy': _dNameToMap(certificate.issuedBy),
    'issuedTo': _dNameToMap(certificate.issuedTo),
    'validNotAfterDate': certificate.validNotAfterDate,
    'validNotBeforeDate': certificate.validNotBeforeDate,
    'x509Certificate': certificate.x509Certificate,
  };
}

/// The reply of `getCertificate` as an [SslCertificate]. The certificate is
/// built by [SslCertificate.fromMap], so it keeps filling the names and dates
/// from the X509 data when Java did not send them.
SslCertificate? sslCertificateFromApi(
  pigeon.AndroidSslCertificate? certificate,
) {
  return SslCertificate.fromMap(_sslCertificateToMap(certificate));
}

// Conversions of the event payloads of `InAppWebViewFlutterApi` (the Java side
// sends typed classes; the platform interface types keep their deprecated
// aliases, so the types with aliases are built by their `fromMap` from the
// same keys the old maps had, and the others by their constructor).

/// A [WebResourceRequest] received from Java.
WebResourceRequest webResourceRequestFromApi(
  pigeon.AndroidWebResourceRequest request,
) {
  return WebResourceRequest(
    url: WebUri(request.url!),
    headers: request.headers?.cast<String, String>(),
    method: request.method,
    hasGesture: request.hasGesture,
    isForMainFrame: request.isForMainFrame,
    isRedirect: request.isRedirect,
  );
}

/// A [WebResourceResponse] received from Java (`onReceivedHttpError`).
WebResourceResponse webResourceResponseFromApi(
  pigeon.AndroidWebResourceResponse response,
) {
  final result = WebResourceResponse(
    data: response.data,
    headers: response.headers?.cast<String, String>(),
    reasonPhrase: response.reasonPhrase,
    statusCode: response.statusCode,
  );
  result.contentEncoding = response.contentEncoding;
  result.contentType = response.contentType;
  return result;
}

/// The [WebResourceResponse] that the app returned for `shouldInterceptRequest`,
/// as sent to Java.
pigeon.AndroidWebResourceResponse webResourceResponseToApi(
  WebResourceResponse response,
) {
  return pigeon.AndroidWebResourceResponse(
    contentType: response.contentType,
    contentEncoding: response.contentEncoding,
    statusCode: response.statusCode,
    reasonPhrase: response.reasonPhrase,
    headers: response.headers?.cast<String?, String?>(),
    data: response.data,
  );
}

/// A [DownloadStartRequest] received from Java.
DownloadStartRequest downloadStartRequestFromApi(
  pigeon.AndroidDownloadStartRequest request,
) {
  return DownloadStartRequest(
    url: WebUri(request.url),
    userAgent: request.userAgent,
    contentDisposition: request.contentDisposition,
    mimeType: request.mimeType,
    contentLength: request.contentLength,
    suggestedFilename: request.suggestedFilename,
    textEncodingName: request.textEncodingName,
  );
}

/// A [ShowFileChooserRequest] received from Java.
ShowFileChooserRequest showFileChooserRequestFromApi(
  pigeon.AndroidShowFileChooserRequest request,
) {
  return ShowFileChooserRequest(
    mode: ShowFileChooserRequestMode.fromNativeValue(request.mode)!,
    acceptTypes: List<String>.from(request.acceptTypes.cast<String>()),
    isCaptureEnabled: request.isCaptureEnabled,
    title: request.title,
    filenameHint: request.filenameHint,
  );
}

Map<String, dynamic> _urlRequestToMap(pigeon.AndroidURLRequest request) {
  return {
    'url': request.url,
    'method': request.method,
    'headers': request.headers,
    'body': request.body,
  };
}

/// A [NavigationAction] received from Java.
NavigationAction navigationActionFromApi(
  pigeon.AndroidNavigationAction action,
) {
  return NavigationAction.fromMap({
    'request': _urlRequestToMap(action.request),
    'isForMainFrame': action.isForMainFrame,
    'hasGesture': action.hasGesture,
    'isRedirect': action.isRedirect,
  })!;
}

/// A [CreateWindowAction] received from Java.
CreateWindowAction createWindowActionFromApi(
  pigeon.AndroidCreateWindowAction action,
) {
  return CreateWindowAction.fromMap({
    'request': _urlRequestToMap(action.request),
    'isForMainFrame': action.isForMainFrame,
    'hasGesture': action.hasGesture,
    'isRedirect': action.isRedirect,
    'windowId': action.windowId,
    'isDialog': action.isDialog,
  })!;
}

Map<String, dynamic> _protectionSpaceToMap(
  pigeon.AndroidURLProtectionSpace protectionSpace,
) {
  return {
    'host': protectionSpace.host,
    'protocol': protectionSpace.protocol,
    'realm': protectionSpace.realm,
    'port': protectionSpace.port,
    'sslCertificate': _sslCertificateToMap(protectionSpace.sslCertificate),
    'sslError': protectionSpace.sslError == null
        ? null
        : {
            'code': protectionSpace.sslError!.code,
            'message': protectionSpace.sslError!.message,
          },
  };
}

/// An [HttpAuthenticationChallenge] received from Java.
HttpAuthenticationChallenge httpAuthenticationChallengeFromApi(
  pigeon.AndroidHttpAuthenticationChallenge challenge,
) {
  final credential = challenge.proposedCredential;
  return HttpAuthenticationChallenge.fromMap({
    'protectionSpace': _protectionSpaceToMap(challenge.protectionSpace),
    'previousFailureCount': challenge.previousFailureCount,
    'proposedCredential': credential == null
        ? null
        : {'username': credential.username, 'password': credential.password},
  })!;
}

/// A [ServerTrustChallenge] received from Java.
ServerTrustChallenge serverTrustChallengeFromApi(
  pigeon.AndroidServerTrustChallenge challenge,
) {
  return ServerTrustChallenge.fromMap({
    'protectionSpace': _protectionSpaceToMap(challenge.protectionSpace),
  })!;
}

/// A [ClientCertChallenge] received from Java.
ClientCertChallenge clientCertChallengeFromApi(
  pigeon.AndroidClientCertChallenge challenge,
) {
  return ClientCertChallenge.fromMap({
    'protectionSpace': _protectionSpaceToMap(challenge.protectionSpace),
    'principals': challenge.principals,
    'keyTypes': challenge.keyTypes,
  })!;
}

/// A [WebMessage] as sent to Java: the bytes of an array buffer go in
/// `arrayBuffer`, any other data in `data`.
pigeon.AndroidWebMessage webMessageToApi(WebMessage message) {
  final data = message.data;
  return pigeon.AndroidWebMessage(
    data: data is Uint8List ? null : data?.toString(),
    arrayBuffer: data is Uint8List ? data : null,
    type: message.type.toNativeValue()!,
    ports: (message.ports ?? const <IWebMessagePort>[]).map((port) {
      final map = port.toMap();
      return pigeon.AndroidWebMessagePortRef(
        index: map['index'] as int,
        webMessageChannelId: map['webMessageChannelId'] as String,
      );
    }).toList(),
  );
}

/// A [ContextMenu] as sent to Java (the callbacks stay in Dart). The settings
/// are the `settings` of the menu or, when not set, its deprecated `options`.
pigeon.AndroidContextMenu contextMenuToApi(ContextMenu contextMenu) {
  final hideDefaultSystemContextMenuItems =
      contextMenu.settings?.hideDefaultSystemContextMenuItems ??
      // ignore: deprecated_member_use
      contextMenu.options?.hideDefaultSystemContextMenuItems;
  return pigeon.AndroidContextMenu(
    menuItems: contextMenu.menuItems
        .map(
          (item) => pigeon.AndroidContextMenuItem(
            id: item.id as int,
            title: item.title,
            // ignore: deprecated_member_use
            androidId: item.androidId,
            // ignore: deprecated_member_use
            iosId: item.iosId,
          ),
        )
        .toList(),
    settings: hideDefaultSystemContextMenuItems != null
        ? pigeon.AndroidContextMenuSettings(
            hideDefaultSystemContextMenuItems:
                hideDefaultSystemContextMenuItems,
          )
        : null,
  );
}

/// An [InAppWebViewRect] as sent to Java.
pigeon.AndroidRect rectToApi(InAppWebViewRect rect) {
  return pigeon.AndroidRect(
    x: rect.x,
    y: rect.y,
    width: rect.width,
    height: rect.height,
  );
}

/// A [ScreenshotConfiguration] as sent to Java.
pigeon.AndroidScreenshotConfiguration screenshotConfigurationToApi(
  ScreenshotConfiguration configuration,
) {
  return pigeon.AndroidScreenshotConfiguration(
    rect: configuration.rect != null ? rectToApi(configuration.rect!) : null,
    snapshotWidth: configuration.snapshotWidth,
    compressFormat: configuration.compressFormat.toNativeValue()!,
    quality: configuration.quality,
    afterScreenUpdates: configuration.afterScreenUpdates,
  );
}
