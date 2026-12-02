//
//  URLRequest.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 19/02/21.
//

import Foundation
import Flutter

extension URLRequest {
    public init(fromPluginMap: [String:Any?]) {
        self.init(fromNavigationRequest: WebViewNavigationRequest(
            url: fromPluginMap["url"] as? String,
            method: fromPluginMap["method"] as? String,
            headers: fromPluginMap["headers"] as? [String: String],
            body: fromPluginMap["body"] as? FlutterStandardTypedData,
            allowsCellularAccess: fromPluginMap["allowsCellularAccess"] as? Bool,
            allowsConstrainedNetworkAccess: fromPluginMap["allowsConstrainedNetworkAccess"] as? Bool,
            allowsExpensiveNetworkAccess: fromPluginMap["allowsExpensiveNetworkAccess"] as? Bool,
            cachePolicy: (fromPluginMap["cachePolicy"] as? Int).map { Int64($0) },
            httpShouldHandleCookies: fromPluginMap["httpShouldHandleCookies"] as? Bool,
            httpShouldUsePipelining: fromPluginMap["httpShouldUsePipelining"] as? Bool,
            networkServiceType: (fromPluginMap["networkServiceType"] as? Int).map { Int64($0) },
            timeoutInterval: fromPluginMap["timeoutInterval"] as? Double,
            mainDocumentUrl: fromPluginMap["mainDocumentURL"] as? String,
            assumesHttp3Capable: fromPluginMap["assumesHTTP3Capable"] as? Bool,
            attribution: (fromPluginMap["attribution"] as? UInt).flatMap { Int64(exactly: $0) }
        ))
    }

    init(fromNavigationRequest request: WebViewNavigationRequest) {
        self.init(url: request.url.flatMap { URL(string: $0) } ?? Self.blankNavigationUrl)
        if let method = request.method {
            httpMethod = method
        }
        if let body = request.body {
            httpBody = body.data
        }
        if let headers = request.headers {
            for (key, value) in headers {
                setValue(value, forHTTPHeaderField: key)
            }
        }
        if let value = request.allowsCellularAccess {
            allowsCellularAccess = value
        }
        if let value = request.allowsConstrainedNetworkAccess {
            allowsConstrainedNetworkAccess = value
        }
        if let value = request.allowsExpensiveNetworkAccess {
            allowsExpensiveNetworkAccess = value
        }
        if let value = request.cachePolicy {
            cachePolicy = UInt(exactly: value).flatMap(CachePolicy.init(rawValue:)) ?? .useProtocolCachePolicy
        }
        if let value = request.httpShouldHandleCookies {
            httpShouldHandleCookies = value
        }
        if let value = request.httpShouldUsePipelining {
            httpShouldUsePipelining = value
        }
        if let value = request.networkServiceType {
            networkServiceType = UInt(exactly: value).flatMap(NetworkServiceType.init(rawValue:)) ?? .default
        }
        if let value = request.timeoutInterval, value.isFinite {
            timeoutInterval = value
        }
        if let value = request.mainDocumentUrl {
            mainDocumentURL = URL(string: value)
        }
        if let value = request.assumesHttp3Capable {
            assumesHTTP3Capable = value
        }
        if let rawValue = request.attribution.flatMap({ UInt(exactly: $0) }),
           let value = URLRequest.Attribution(rawValue: rawValue) {
            attribution = value
        }
    }

    private static let blankNavigationUrl = URL(string: "about:blank")!
    
    public func toMap () -> [String:Any?] {
        var _allowsConstrainedNetworkAccess: Bool? = nil
        var _allowsExpensiveNetworkAccess: Bool? = nil
        _allowsConstrainedNetworkAccess = allowsConstrainedNetworkAccess
        _allowsExpensiveNetworkAccess = allowsExpensiveNetworkAccess
        var _assumesHTTP3Capable: Bool? = nil
        _assumesHTTP3Capable = assumesHTTP3Capable
        var _attribution: UInt? = nil
        _attribution = attribution.rawValue
        return [
            "url": url?.absoluteString,
            "method": httpMethod,
            "headers": allHTTPHeaderFields,
            "body": httpBody.map(FlutterStandardTypedData.init(bytes:)),
            "allowsCellularAccess": allowsCellularAccess,
            "allowsConstrainedNetworkAccess": _allowsConstrainedNetworkAccess,
            "allowsExpensiveNetworkAccess": _allowsExpensiveNetworkAccess,
            "cachePolicy": cachePolicy.rawValue,
            "httpShouldHandleCookies": httpShouldHandleCookies,
            "httpShouldUsePipelining": httpShouldUsePipelining,
            "networkServiceType": networkServiceType.rawValue,
            "timeoutInterval": timeoutInterval,
            "mainDocumentURL": mainDocumentURL?.absoluteString,
            "assumesHTTP3Capable": _assumesHTTP3Capable,
            "attribution": _attribution
        ]
    }
}
