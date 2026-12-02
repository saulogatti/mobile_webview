import Foundation
import Flutter

extension WebMessageData {
    func nativeMessage(in webView: InAppWebView) throws -> WebMessage {
        let nativePorts = try ports.map { reference in
            try WebMessage.resolvePort(in: webView, channelId: reference.channelId, index: reference.index)
        }
        return try payload.nativeMessage(ports: nativePorts)
    }
}

extension WebMessagePayload {
    func nativeMessage(ports: [WebMessagePort]? = nil) throws -> WebMessage {
        switch self {
        case let text as WebMessageText:
            return WebMessage(data: text.value, type: .string, ports: ports)
        case let bytes as WebMessageBytes:
            return WebMessage(data: bytes.value, type: .arrayBuffer, ports: ports)
        default:
            throw PigeonError(code: "invalid_web_message", message: "Unsupported web message payload.", details: nil)
        }
    }
}

func decodeWebMessagePayload(_ message: [String: Any]) -> WebMessagePayload? {
    guard let rawType = message["type"] as? Int,
          let type = WebMessageType(rawValue: rawType), let data = message["data"] else {
        return nil
    }
    switch type {
    case .string:
        guard data is NSNull || data is String else { return nil }
        return WebMessageText(value: data as? String)
    case .arrayBuffer:
        guard let bytes = data as? [UInt8] else { return nil }
        return WebMessageBytes(value: FlutterStandardTypedData(bytes: Data(bytes)))
    }
}
