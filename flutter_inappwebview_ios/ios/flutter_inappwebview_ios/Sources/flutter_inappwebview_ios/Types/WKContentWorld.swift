//
//  WKContentWorld.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 19/02/21.
//

import Foundation
import WebKit

extension WKContentWorld {
    // Workaround to create stored properties in an extension:
    // https://valv0.medium.com/computed-properties-and-extensions-a-pure-swift-approach-64733768112c
    
    private static var _windowId = [String: Int64?]()

    var windowId: Int64? {
        get {
            let tmpAddress = String(format: "%p", unsafeBitCast(self, to: Int.self))
            return WKContentWorld._windowId[tmpAddress] ?? nil
        }
        set(newValue) {
            let tmpAddress = String(format: "%p", unsafeBitCast(self, to: Int.self))
            WKContentWorld._windowId[tmpAddress] = newValue
        }
    }
    
    public static func fromMap(map: [String:Any?]?, windowId: Int64?) -> WKContentWorld? {
        guard let name = map?["name"] as? String else {
            return nil
        }
        return forPlugin(name: name, windowId: windowId)
    }

    static func forPlugin(name: String, windowId: Int64?) -> WKContentWorld {
        let resolvedName: String
        if let windowId = windowId, name != "page" {
            resolvedName = WKUserContentController.WINDOW_ID_PREFIX + String(windowId) + "-" + name
        } else {
            resolvedName = name
        }
        let contentWorld = Util.getContentWorld(name: resolvedName)
        contentWorld.windowId = name != "page" ? windowId : nil
        return contentWorld
    }
}
