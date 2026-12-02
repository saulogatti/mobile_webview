import 'dart:typed_data';

import 'package:flutter_inappwebview_ios/src/web_message/web_message_api.g.dart' as pigeon;
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

pigeon.WebMessageData encodeWebMessage(WebMessage message) {
  final payload = encodeWebMessagePayload(message);
  final ports = message.ports?.map((port) {
    final reference = port.toMap();
    final channelId = reference['webMessageChannelId'];
    final index = reference['index'];
    if (channelId is! String || index is! int) {
      throw ArgumentError('Expected an iOS web message port.');
    }
    return pigeon.WebMessagePortReference(channelId: channelId, index: index);
  }).toList();
  return pigeon.WebMessageData(payload: payload, ports: ports ?? []);
}

pigeon.WebMessagePayload encodeWebMessagePayload(WebMessage message) {
  final Object? data = message.data;
  if (message.type == WebMessageType.STRING && data is String?) {
    return pigeon.WebMessageText(value: data);
  }
  if (message.type == WebMessageType.ARRAY_BUFFER && data is Uint8List) {
    return pigeon.WebMessageBytes(value: data);
  }
  throw ArgumentError('The payload does not match the web message type.');
}

WebMessage decodeWebMessagePayload(pigeon.WebMessagePayload payload) => switch (payload) {
  pigeon.WebMessageText(:final value) => WebMessage(data: value),
  pigeon.WebMessageBytes(:final value) => WebMessage(data: value, type: WebMessageType.ARRAY_BUFFER),
};
