//
//  HeadlessInAppWebViewManager.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 10/05/2020.
//

import Flutter
import Foundation

public class HeadlessInAppWebViewManager: NSObject, Disposable, HeadlessWebViewManagerHostApi {
    private var messenger: FlutterBinaryMessenger?
    var plugin: InAppWebViewFlutterPlugin?
    var webViews: [String: HeadlessInAppWebView?] = [:]
    
    init(plugin: InAppWebViewFlutterPlugin) {
        let messenger = plugin.registrar.messenger()
        super.init()
        self.plugin = plugin
        self.messenger = messenger
        HeadlessWebViewManagerHostApiSetup.setUp(binaryMessenger: messenger, api: self)
    }

    func run(id: String, initialSize: HeadlessWebViewSize, params: [String: Any?]) throws {
        guard let plugin = plugin else {
            throw PigeonError(code: "HeadlessWebViewManager", message: "The plugin is unavailable.", details: nil)
        }
        guard webViews[id] == nil else {
            throw PigeonError(code: "HeadlessWebViewManager", message: "The headless WebView is already running.", details: nil)
        }
        let creationParams = params as NSDictionary
        let flutterWebView = FlutterWebViewController(plugin: plugin,
            withFrame: CGRect.zero,
            viewIdentifier: id,
            params: creationParams)
        let headlessInAppWebView = HeadlessInAppWebView(plugin: plugin, id: id, flutterWebView: flutterWebView)
        webViews[id] = headlessInAppWebView
        
        headlessInAppWebView.prepare(initialSize: Size2D(width: initialSize.width, height: initialSize.height))
        headlessInAppWebView.onWebViewCreated()
        flutterWebView.makeInitialLoad(params: creationParams)
    }
    
    public func dispose() {
        if let messenger = messenger {
            HeadlessWebViewManagerHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
            self.messenger = nil
        }
        let headlessWebViews = webViews.values
        headlessWebViews.forEach { (headlessWebView: HeadlessInAppWebView?) in
            headlessWebView?.dispose()
        }
        webViews.removeAll()
        plugin = nil
    }
    
    deinit {
        dispose()
    }
}
