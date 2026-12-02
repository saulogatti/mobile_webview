//
//  WKFrameInfo.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 19/02/21.
//

import Foundation
import WebKit

extension WKFrameInfo {
    var pluginRequest: URLRequest? {
        // Accessing the Swift request getter can trap for a source frame without a request.
        value(forKey: "request") as? URLRequest
    }
    
    public func toMap () -> [String:Any?] {
        var securityOrigin: [String:Any?]? = nil
        securityOrigin = self.securityOrigin.toMap()
        return [
            "isMainFrame": isMainFrame,
            "request": pluginRequest?.toMap(),
            "securityOrigin": securityOrigin
        ]
    }
}
