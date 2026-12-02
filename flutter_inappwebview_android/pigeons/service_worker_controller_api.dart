import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/service_worker_controller_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/ServiceWorkerControllerApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// Request intercepted by the service worker client (the fields of the old
/// `WebResourceRequest` map).
class ServiceWorkerRequest {
  ServiceWorkerRequest({
    required this.url,
    this.headers,
    this.method,
    required this.hasGesture,
    required this.isForMainFrame,
    required this.isRedirect,
  });

  String url;
  Map<String?, String?>? headers;
  String? method;
  bool hasGesture;
  bool isForMainFrame;
  bool isRedirect;
}

/// Response given by Dart for an intercepted request (the fields of the old
/// `WebResourceResponse` map).
class ServiceWorkerResponse {
  ServiceWorkerResponse({
    this.contentType,
    this.contentEncoding,
    this.data,
    this.headers,
    this.statusCode,
    this.reasonPhrase,
  });

  String? contentType;
  String? contentEncoding;
  Uint8List? data;
  Map<String?, String?>? headers;
  int? statusCode;
  String? reasonPhrase;
}

/// Singleton manager. Features that the device does not support answer
/// `false` (or `null` for [getCacheMode]) and the setters do nothing.
@HostApi()
abstract class ServiceWorkerControllerHostApi {
  /// Installs the client that forwards requests to Dart, or a dummy client
  /// when [isNull] is true.
  bool setServiceWorkerClient(bool isNull);

  bool getAllowContentAccess();

  bool getAllowFileAccess();

  bool getBlockNetworkLoads();

  int? getCacheMode();

  void setAllowContentAccess(bool allow);

  void setAllowFileAccess(bool allow);

  void setBlockNetworkLoads(bool flag);

  void setCacheMode(int mode);
}

@FlutterApi()
abstract class ServiceWorkerControllerFlutterApi {
  /// A `null` reply lets the request proceed normally.
  @async
  ServiceWorkerResponse? shouldInterceptRequest(ServiceWorkerRequest request);
}
