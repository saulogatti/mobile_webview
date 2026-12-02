import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/webview_asset_loader_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/WebViewAssetLoaderApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// Response given by Dart for a path handled by a custom `PathHandler` (the
/// fields of the old `WebResourceResponse` map).
class CustomPathHandlerResponse {
  CustomPathHandlerResponse({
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

/// One instance per custom path handler: `messageChannelSuffix` is the
/// handler id. There is no Dart -> Java call.
@FlutterApi()
abstract class CustomPathHandlerFlutterApi {
  /// A `null` reply makes the loader skip the path.
  @async
  CustomPathHandlerResponse? handle(String path);
}
