//
//  WebMessage.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 10/03/21.
//

import Foundation
import Flutter

public class WebMessage: NSObject, Disposable {
    var data: Any?
    var type: WebMessageType
    var ports: [WebMessagePort]?
    
    var jsData: String {
        var jsData: String = "null"
        if let messageData = data {
            if type == .arrayBuffer, let messageDataArrayBuffer = messageData as? FlutterStandardTypedData {
                jsData = "new Uint8Array(\(Array(messageDataArrayBuffer.data))).buffer"
            } else if let messageDataString = messageData as? String {
                jsData = Util.javaScriptStringLiteral(messageDataString)
            }
        }
        return jsData
    }
    
    static func resolvePort(in webView: InAppWebView, channelId: String, index: Int64) throws -> WebMessagePort {
        guard let channel = webView.webMessageChannels[channelId] else {
            throw NSError(domain: "Unknown web message port", code: 0)
        }
        return try channel.port(at: index)
    }

    func javaScriptTransferList(in webView: InAppWebView, excluding source: WebMessagePort? = nil) throws -> String {
        let ports = self.ports ?? []
        var transferred = Set<ObjectIdentifier>()
        let references = try ports.map { port -> String in
            guard port !== source, transferred.insert(ObjectIdentifier(port)).inserted,
                  !port.isStarted, !port.isClosed, !port.isTransferred,
                  let channel = port.webMessageChannel, channel.webView === webView else {
                throw NSError(domain: "The web message contains a port that cannot be transferred", code: 0)
            }
            let channelID = Util.javaScriptStringLiteral(channel.id)
            let name = Util.javaScriptStringLiteral(port.name)
            return "\(WebMessageChannelJS.WEB_MESSAGE_CHANNELS_VARIABLE_NAME())[\(channelID)][\(name)]"
        }
        ports.forEach { $0.isTransferred = true }
        return "[" + references.joined(separator: ", ") + "]"
    }

    public init(data: Any?, type: WebMessageType, ports: [WebMessagePort]?) {
        self.type = type
        super.init()
        self.data = data
        self.ports = ports
    }
    
    public static func fromMap(map: [String: Any?]) -> WebMessage {
        let portMapList = map["ports"] as? [[String: Any?]]
        var ports: [WebMessagePort]? = nil
        if let portMapList = portMapList, !portMapList.isEmpty {
            ports = []
            portMapList.forEach { (portMap) in
                ports?.append(WebMessagePort.fromMap(map: portMap))
            }
        }
        
        return WebMessage(
            data: map["data"] as? Any,
            type: WebMessageType.init(rawValue: map["type"] as! Int)!,
            ports: ports)
    }
    
    public func toMap () -> [String: Any?] {
        return [
            "data": type == .arrayBuffer && data is [UInt8] ? Data(data as! [UInt8]) : data,
            "type": type.rawValue
        ]
    }
    
    public func dispose() {
        ports?.removeAll()
    }
    
    deinit {
        debugPrint("WebMessage - dealloc")
        dispose()
    }
}

public enum WebMessageType: Int {
    case string = 0
    case arrayBuffer = 1
}
