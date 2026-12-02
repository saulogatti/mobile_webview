import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/web_message_listener_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/WebMessageListenerApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// A `WebMessage` exchanged with the page. [type] is the native value of
/// `WebMessageType` (0 string, 1 array buffer). A string message carries
/// [data]; an array buffer message carries [arrayBuffer].
class WebMessageListenerMessage {
  WebMessageListenerMessage({this.data, this.arrayBuffer, required this.type});

  String? data;
  Uint8List? arrayBuffer;
  int type;
}

/// Per-listener API (`messageChannelSuffix` = web message listener id). The
/// listener itself is added by the WebView command `addWebMessageListener`.
/// `postMessage` is a no-op when the listener does not belong to an
/// `InAppWebView`.
@HostApi()
abstract class WebMessageListenerHostApi {
  /// Posts [message] to the page through the `JavaScriptReplyProxy` of the
  /// last message received.
  void postMessage(WebMessageListenerMessage message);
}

/// Java to Dart events (`messageChannelSuffix` = web message listener id).
@FlutterApi()
abstract class WebMessageListenerFlutterApi {
  void onPostMessage(
    WebMessageListenerMessage? message,
    String? sourceOrigin,
    bool isMainFrame,
  );
}
