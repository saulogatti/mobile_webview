//
//  CustomSchemeHandler.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 25/10/2019.
//

import Foundation
import WebKit

public class CustomSchemeHandler: NSObject, WKURLSchemeHandler {
    private var activeTasks: [ObjectIdentifier: WKURLSchemeTask] = [:]

    public func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url else {
            urlSchemeTask.didFailWithError(URLError(.badURL))
            return
        }
        guard let channel = (webView as? InAppWebView)?.channelDelegate else {
            urlSchemeTask.didFailWithError(URLError(.resourceUnavailable))
            return
        }

        let taskID = ObjectIdentifier(urlSchemeTask)
        activeTasks[taskID] = urlSchemeTask
        let takeTask = { [weak self, weak urlSchemeTask] () -> WKURLSchemeTask? in
            // A reply for a stopped task must never be delivered to a later task.
            guard urlSchemeTask != nil else { return nil }
            return self?.activeTasks.removeValue(forKey: taskID)
        }
        let callback = WebViewChannelDelegate.LoadResourceWithCustomSchemeCallback()
        callback.nonNullSuccess = { response in
            if let task = takeTask() {
                let urlResponse = URLResponse(
                    url: url,
                    mimeType: response.contentType,
                    expectedContentLength: response.data.count,
                    textEncodingName: response.contentEncoding
                )
                task.didReceive(urlResponse)
                task.didReceive(response.data)
                task.didFinish()
            }
            return false
        }
        let fail = {
            takeTask()?.didFailWithError(URLError(.resourceUnavailable))
        }
        callback.defaultBehaviour = { _ in fail() }
        callback.error = { _, _, _ in fail() }

        let request = WebResourceRequest(fromURLRequest: urlSchemeTask.request)
        channel.onLoadResourceWithCustomScheme(request: request, callback: callback)
    }

    public func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {
        activeTasks.removeValue(forKey: ObjectIdentifier(urlSchemeTask))
    }
}
