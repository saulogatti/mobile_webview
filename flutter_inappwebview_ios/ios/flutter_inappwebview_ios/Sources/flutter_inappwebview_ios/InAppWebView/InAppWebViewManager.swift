//
//  InAppWebViewManager.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 08/12/2019.
//

import Foundation
import WebKit
import Flutter

public class InAppWebViewManager: NSObject, Disposable, JavaScriptBridgeConfigurationHostApi, WebViewManagerHostApi {
    var plugin: InAppWebViewFlutterPlugin?
    private var webViewForUserAgent: WKWebView?
    private var defaultUserAgent: String?
    private var userAgentReplies: [(String?) -> Void] = []
    private var messenger: FlutterBinaryMessenger?
    
    var keepAliveWebViews: [String:FlutterWebViewController?] = [:]
    var windowWebViews: [Int64:WebViewTransport] = [:]
    var windowAutoincrementId: Int64 = 0
    
    init(plugin: InAppWebViewFlutterPlugin) {
        let messenger = plugin.registrar.messenger()
        super.init()
        self.plugin = plugin
        self.messenger = messenger
        JavaScriptBridgeConfigurationHostApiSetup.setUp(binaryMessenger: messenger, api: self)
        WebViewManagerHostApiSetup.setUp(binaryMessenger: messenger, api: self)
    }

    func handlesURLScheme(urlScheme: String) -> Bool {
        WKWebView.handlesURLScheme(urlScheme)
    }
    
    func setJavaScriptBridgeName(bridgeName: String) throws {
        let identifier = bridgeName.range(of: "^[A-Za-z_][A-Za-z0-9_]*$", options: .regularExpression)
        guard identifier == bridgeName.startIndex..<bridgeName.endIndex else {
            throw PigeonError(
                code: "invalid_javascript_bridge_name",
                message: "Use letters, digits, or underscores for the JavaScript bridge name, starting with a letter or underscore.",
                details: nil
            )
        }
        JavaScriptBridgeJS.set_JAVASCRIPT_BRIDGE_NAME(bridgeName: bridgeName)
    }

    func getJavaScriptBridgeName() -> String {
        JavaScriptBridgeJS.get_JAVASCRIPT_BRIDGE_NAME()
    }

    public func getDefaultUserAgent(completionHandler: @escaping (_ value: String?) -> Void) {
        if let defaultUserAgent = defaultUserAgent {
            completionHandler(defaultUserAgent)
            return
        }
        userAgentReplies.append(completionHandler)
        guard webViewForUserAgent == nil else { return }

        let webView = WKWebView()
        webViewForUserAgent = webView
        webView.evaluateJavaScript("navigator.userAgent") { [weak self, weak webView] value, error in
            guard let self = self, let webView = webView, self.webViewForUserAgent === webView else { return }
            if let error = error { print(error.localizedDescription) }
            self.defaultUserAgent = value as? String
            self.completeUserAgentRequests(self.defaultUserAgent)
        }
    }

    func getDefaultUserAgent(completion: @escaping (Result<String?, Error>) -> Void) {
        getDefaultUserAgent(completionHandler: { value in completion(.success(value)) })
    }

    private func completeUserAgentRequests(_ value: String?) {
        webViewForUserAgent = nil
        let replies = userAgentReplies
        userAgentReplies.removeAll()
        replies.forEach { $0(value) }
    }
    
    public func disposeKeepAlive(keepAliveId: String) {
        if let flutterWebView = keepAliveWebViews[keepAliveId] as? FlutterWebViewController {
            flutterWebView.keepAliveId = nil
            flutterWebView.dispose(removeFromSuperview: true)
            keepAliveWebViews[keepAliveId] = nil
        }
    }
    
    public func clearAllCache(includeDiskFiles: Bool, completionHandler: @escaping () -> Void) {
        var websiteDataTypes = Set([WKWebsiteDataTypeMemoryCache])
        if includeDiskFiles {
            websiteDataTypes.insert(WKWebsiteDataTypeDiskCache)
            websiteDataTypes.insert(WKWebsiteDataTypeFetchCache)
            websiteDataTypes.insert(WKWebsiteDataTypeOfflineWebApplicationCache)
        }
        let date = NSDate(timeIntervalSince1970: 0)
        WKWebsiteDataStore.default().removeData(ofTypes: websiteDataTypes, modifiedSince: date as Date, completionHandler: completionHandler)
    }
    
    func clearAllCache(includeDiskFiles: Bool, completion: @escaping (Result<Void, Error>) -> Void) {
        clearAllCache(includeDiskFiles: includeDiskFiles, completionHandler: { completion(.success(())) })
    }

    public func dispose() {
        if let messenger = messenger {
            JavaScriptBridgeConfigurationHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
            WebViewManagerHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
            self.messenger = nil
        }
        let keepAliveWebViewValues = keepAliveWebViews.values
        keepAliveWebViewValues.forEach {(keepAliveWebView: FlutterWebViewController?) in
            if let keepAliveId = keepAliveWebView?.keepAliveId {
                disposeKeepAlive(keepAliveId: keepAliveId)
            }
        }
        keepAliveWebViews.removeAll()
        windowWebViews.removeAll()
        defaultUserAgent = nil
        completeUserAgentRequests(nil)
        plugin = nil
    }
    
    deinit {
        dispose()
    }
}
