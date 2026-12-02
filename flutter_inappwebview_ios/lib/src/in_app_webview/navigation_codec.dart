import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

pigeon.WebViewNavigationRequest encodeNavigationRequest(URLRequest request) =>
    pigeon.WebViewNavigationRequest(
      url: request.url?.toString(),
      method: request.method,
      headers: request.headers,
      body: request.body,
      allowsCellularAccess: request.allowsCellularAccess,
      allowsConstrainedNetworkAccess: request.allowsConstrainedNetworkAccess,
      allowsExpensiveNetworkAccess: request.allowsExpensiveNetworkAccess,
      cachePolicy: request.cachePolicy?.toNativeValue(),
      httpShouldHandleCookies: request.httpShouldHandleCookies,
      httpShouldUsePipelining: request.httpShouldUsePipelining,
      networkServiceType: request.networkServiceType?.toNativeValue(),
      timeoutInterval: request.timeoutInterval,
      mainDocumentUrl: request.mainDocumentURL?.toString(),
      assumesHttp3Capable: request.assumesHTTP3Capable,
      attribution: request.attribution?.toNativeValue(),
    );

pigeon.WebViewSimulatedResponse? encodeSimulatedResponse(URLResponse? response) {
  if (response == null) return null;
  return pigeon.WebViewSimulatedResponse(
    url: response.url?.toString(),
    mimeType: response.mimeType,
    expectedContentLength: response.expectedContentLength,
    textEncodingName: response.textEncodingName,
  );
}

WebUri? decodeNavigationUrl(String? url) => url == null ? null : WebUri(url);

WebHistory? decodeNavigationHistory(pigeon.WebViewHistorySnapshot? snapshot) {
  if (snapshot == null) return null;
  return WebHistory(
    currentIndex: snapshot.currentIndex,
    list: [
      for (final item in snapshot.items)
        WebHistoryItem(
          index: item.index,
          offset: item.offset,
          originalUrl: WebUri(item.originalUrl),
          title: item.title,
          url: WebUri(item.url),
        ),
    ],
  );
}

NavigationAction decodeNavigationAction(pigeon.WebViewNavigationAction action) =>
    NavigationAction.fromMap(_navigationActionMap(action))!;

FrameInfo decodeNavigationFrame(pigeon.WebViewNavigationFrame frame) => FrameInfo.fromMap(_frameMap(frame))!;

CreateWindowAction decodeNewWindowRequest(pigeon.WebViewNewWindowRequest request) {
  final features = request.features;
  return CreateWindowAction.fromMap({
    ..._navigationActionMap(request.action),
    'windowId': request.windowId,
    'isDialog': request.isDialog,
    'windowFeatures': <String, Object?>{
      'allowsResizing': features.allowsResizing,
      'height': features.height,
      'menuBarVisibility': features.menuBarVisibility,
      'statusBarVisibility': features.statusBarVisibility,
      'toolbarsVisibility': features.toolbarsVisibility,
      'width': features.width,
      'x': features.x,
      'y': features.y,
    },
  })!;
}

Map<String, Object?> _navigationActionMap(pigeon.WebViewNavigationAction action) => {
  'request': _requestMap(action.request),
  'isForMainFrame': action.isForMainFrame,
  'navigationType': action.navigationType,
  'sourceFrame': _frameMap(action.sourceFrame),
  'targetFrame': _frameMap(action.targetFrame),
  'shouldPerformDownload': action.shouldPerformDownload,
};

Map<String, Object?> navigationResponseMap(pigeon.WebViewNavigationResponse response) => {
  'isForMainFrame': response.isForMainFrame,
  'canShowMIMEType': response.canShowMimeType,
  'response': <String, Object?>{
    'url': response.url,
    'mimeType': response.mimeType,
    'suggestedFilename': response.suggestedFilename,
    'textEncodingName': response.textEncodingName,
    'expectedContentLength': response.expectedContentLength,
    'headers': response.headers,
    'statusCode': response.statusCode,
  },
};

WebResourceRequest decodeResourceRequest(pigeon.WebViewResourceRequest request) => WebResourceRequest(
  url: WebUri(request.url),
  headers: request.headers,
  isRedirect: request.isRedirect,
  hasGesture: request.hasGesture,
  isForMainFrame: request.isForMainFrame,
  method: request.method,
);

WebResourceError decodeResourceError(pigeon.WebViewResourceError error) => WebResourceError(
  description: error.errorDescription,
  type: WebResourceErrorType.fromNativeValue(error.code) ?? WebResourceErrorType.UNKNOWN,
);

WebResourceResponse decodeResourceResponse(pigeon.WebViewResourceResponse response) => WebResourceResponse(
  contentType: response.contentType,
  contentEncoding: response.contentEncoding,
  data: response.data,
  headers: response.headers,
  statusCode: response.statusCode,
  reasonPhrase: response.reasonPhrase,
);

pigeon.WebViewNavigationPolicy? encodeNavigationPolicy(int? value) => switch (value) {
  0 => pigeon.WebViewNavigationPolicy.cancel,
  1 => pigeon.WebViewNavigationPolicy.allow,
  2 => pigeon.WebViewNavigationPolicy.download,
  _ => null,
};

Map<String, Object?>? _requestMap(pigeon.WebViewNavigationRequest? request) => request == null
    ? null
    : {
        'url': request.url,
        'method': request.method,
        'headers': request.headers,
        'body': request.body,
        'allowsCellularAccess': request.allowsCellularAccess,
        'allowsConstrainedNetworkAccess': request.allowsConstrainedNetworkAccess,
        'allowsExpensiveNetworkAccess': request.allowsExpensiveNetworkAccess,
        'cachePolicy': request.cachePolicy,
        'httpShouldHandleCookies': request.httpShouldHandleCookies,
        'httpShouldUsePipelining': request.httpShouldUsePipelining,
        'networkServiceType': request.networkServiceType,
        'timeoutInterval': request.timeoutInterval,
        'mainDocumentURL': request.mainDocumentUrl,
        'assumesHTTP3Capable': request.assumesHttp3Capable,
        'attribution': request.attribution,
      };

Map<String, Object?>? _frameMap(pigeon.WebViewNavigationFrame? frame) => frame == null
    ? null
    : {
        'isMainFrame': frame.isMainFrame,
        'request': _requestMap(frame.request),
        'securityOrigin': <String, Object?>{
          'host': frame.securityOrigin.host,
          'port': frame.securityOrigin.port,
          'protocol': frame.securityOrigin.scheme,
        },
      };
