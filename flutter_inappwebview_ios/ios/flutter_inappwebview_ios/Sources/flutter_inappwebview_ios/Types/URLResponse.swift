//
//  URLResponse.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 19/02/21.
//

import Foundation

extension URLResponse {
    public convenience init?(fromPluginMap: [String:Any?]) {
        self.init(fromSimulatedResponse: WebViewSimulatedResponse(
            url: fromPluginMap["url"] as? String,
            mimeType: fromPluginMap["mimeType"] as? String,
            expectedContentLength: fromPluginMap["expectedContentLength"] as? Int64,
            textEncodingName: fromPluginMap["textEncodingName"] as? String
        ))
    }

    convenience init?(fromSimulatedResponse response: WebViewSimulatedResponse) {
        guard let url = URL(string: response.url ?? "about:blank") else { return nil }
        self.init(
            url: url,
            mimeType: response.mimeType,
            expectedContentLength: response.expectedContentLength.flatMap { Int(exactly: $0) } ?? 0,
            textEncodingName: response.textEncodingName
        )
    }
    
    public func toMap () -> [String:Any?] {
        let httpResponse: HTTPURLResponse? = self as? HTTPURLResponse
        return [
            "expectedContentLength": expectedContentLength,
            "mimeType": mimeType,
            "suggestedFilename": suggestedFilename,
            "textEncodingName": textEncodingName,
            "url": url?.absoluteString,
            "headers": httpResponse?.allHeaderFields,
            "statusCode": httpResponse?.statusCode
        ]
    }
}
