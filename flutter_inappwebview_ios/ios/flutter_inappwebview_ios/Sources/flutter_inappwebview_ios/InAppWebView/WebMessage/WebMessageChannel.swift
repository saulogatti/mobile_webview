//
//  WebMessageChannel.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 10/03/21.
//

import Foundation

public class WebMessageChannel: NSObject {
    let id: String
    var portHost: WebMessagePortHost?
    weak var webView: InAppWebView?
    var ports: [WebMessagePort] = []
    
    public init(plugin: InAppWebViewFlutterPlugin, id: String) {
        self.id = id
        super.init()
        self.ports = [
            WebMessagePort(name: "port1", index: 0, webMessageChannelId: self.id, webMessageChannel: self),
            WebMessagePort(name: "port2", index: 1, webMessageChannelId: self.id, webMessageChannel: self)
        ]
        self.portHost = WebMessagePortHost(channel: self, binaryMessenger: plugin.registrar.messenger())
    }
    
    public func initJsInstance(webView: InAppWebView, completionHandler: ((WebMessageChannel?) -> Void)? = nil) {
        self.webView = webView
        if webView.settings?.applePayAPIEnabled != true {
            let channelId = Util.javaScriptStringLiteral(id)
            webView.evaluateJavaScript("""
            (function() {
                \(WebMessageChannelJS.WEB_MESSAGE_CHANNELS_VARIABLE_NAME())[\(channelId)] = new MessageChannel();
                return true;
            })();
            """) { [weak self] value, error in
                completionHandler?(error == nil && value as? Bool == true ? self : nil)
            }
        } else {
            completionHandler?(nil)
        }
    }
    
    public func toMap() -> [String:Any?] {
        return [
            "id": id
        ]
    }

    func port(at index: Int64) throws -> WebMessagePort {
        guard let index = Int(exactly: index), ports.indices.contains(index) else {
            throw NSError(domain: "Unknown web message port", code: 0)
        }
        return ports[index]
    }
    
    public func dispose() {
        portHost?.dispose()
        portHost = nil
        for port in ports {
            port.dispose()
        }
        ports.removeAll()
        let channelId = Util.javaScriptStringLiteral(id)
        webView?.evaluateJavascript(source: """
        (function() {
            var webMessageChannel = \(WebMessageChannelJS.WEB_MESSAGE_CHANNELS_VARIABLE_NAME())[\(channelId)];
            if (webMessageChannel != null) {
                webMessageChannel.port1.close();
                webMessageChannel.port2.close();
                delete \(WebMessageChannelJS.WEB_MESSAGE_CHANNELS_VARIABLE_NAME())[\(channelId)];
            }
        })();
        """)
        webView = nil
    }
    
    deinit {
        debugPrint("WebMessageChannel - dealloc")
        dispose()
    }
}
