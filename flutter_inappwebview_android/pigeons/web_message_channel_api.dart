import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_inappwebview_android',
    dartOut: 'lib/src/pigeon/web_message_channel_api.g.dart',
    javaOut: 'android/src/main/java/com/pichillilorenzo/flutter_inappwebview_android/pigeon/WebMessageChannelApi.java',
    javaOptions: JavaOptions(
      package: 'com.pichillilorenzo.flutter_inappwebview_android.pigeon',
    ),
  ),
)
/// A port transferred with a message: [index] of the port inside the channel
/// [webMessageChannelId].
class WebMessageChannelPortRef {
  WebMessageChannelPortRef({
    required this.index,
    required this.webMessageChannelId,
  });

  int index;
  String webMessageChannelId;
}

/// A `WebMessage`. [type] is the native value of `WebMessageType` (0 string,
/// 1 array buffer). A string message carries [data]; an array buffer message
/// carries [arrayBuffer]. Messages received from the page carry no [ports].
class WebMessageChannelMessage {
  WebMessageChannelMessage({
    this.data,
    this.arrayBuffer,
    required this.type,
    required this.ports,
  });

  String? data;
  Uint8List? arrayBuffer;
  int type;
  List<WebMessageChannelPortRef> ports;
}

/// Per-channel API (`messageChannelSuffix` = web message channel id). The
/// channel itself is created by the WebView command `createWebMessageChannel`.
/// Calls are no-ops when the channel does not belong to an `InAppWebView`.
@HostApi()
abstract class WebMessageChannelHostApi {
  void setWebMessageCallback(int index);

  void postMessage(int index, WebMessageChannelMessage message);

  void close(int index);
}

/// Java to Dart events (`messageChannelSuffix` = web message channel id).
@FlutterApi()
abstract class WebMessageChannelFlutterApi {
  void onMessage(int index, WebMessageChannelMessage? message);
}
