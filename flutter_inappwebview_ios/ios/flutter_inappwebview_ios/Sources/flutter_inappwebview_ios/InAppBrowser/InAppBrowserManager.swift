//
//  InAppBrowserManager.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 18/12/2019.
//

import Flutter
import UIKit
import WebKit
import Foundation

public class InAppBrowserManager: NSObject, Disposable, InAppBrowserManagerHostApi {
    private var messenger: FlutterBinaryMessenger?
    static let WEBVIEW_STORYBOARD = "WebView"
    static let WEBVIEW_STORYBOARD_CONTROLLER_ID = "viewController"
    static let NAV_STORYBOARD_CONTROLLER_ID = "navController"
    var plugin: InAppWebViewFlutterPlugin?

    var navControllers: [String: InAppBrowserNavigationController?] = [:]
    
    init(plugin: InAppWebViewFlutterPlugin) {
        let messenger = plugin.registrar.messenger()
        super.init()
        self.plugin = plugin
        self.messenger = messenger
        InAppBrowserManagerHostApiSetup.setUp(binaryMessenger: messenger, api: self)
    }

    public func prepareInAppBrowserWebViewController(settings: [String: Any?]) -> InAppBrowserWebViewController {
        let browserSettings = InAppBrowserSettings()
        let _ = browserSettings.parse(settings: settings)
        
        let webViewSettings = InAppWebViewSettings()
        let _ = webViewSettings.parse(settings: settings)
        
        let webViewController = InAppBrowserWebViewController()
        webViewController.plugin = plugin
        webViewController.browserSettings = browserSettings
        webViewController.isHidden = browserSettings.hidden
        webViewController.webViewSettings = webViewSettings
        return webViewController
    }
    
    func open(request: InAppBrowserOpenRequest) throws {
        guard navControllers[request.id] == nil else {
            throw PigeonError(code: "InAppBrowserManager", message: "The browser is already open.", details: nil)
        }
        let browser = prepareInAppBrowserWebViewController(settings: request.settings)
        browser.id = request.id
        browser.windowId = request.windowId
        browser.contextMenu = request.contextMenu.mapValues { $0 ?? NSNull() }
        browser.initialUserScripts = request.initialUserScripts.map { script in script.mapValues { $0 ?? NSNull() } }
        browser.pullToRefreshInitialSettings = request.pullToRefreshSettings
        browser.menuItems = request.menuItems.compactMap(InAppBrowserMenuItem.fromMap(map:))

        switch request.source {
        case let source as InAppBrowserUrlSource:
            browser.initialUrlRequest = URLRequest(fromNavigationRequest: source.request)
        case let source as InAppBrowserFileSource:
            browser.initialFile = source.assetFilePath
        case let source as InAppBrowserDataSource:
            guard let baseURL = URL(string: source.baseUrl) else {
                throw PigeonError(code: "InAppBrowserManager", message: "Invalid base URL.", details: nil)
            }
            browser.initialData = source.data
            browser.initialMimeType = source.mimeType
            browser.initialEncoding = source.encoding
            browser.initialBaseUrl = baseURL.absoluteString
        default:
            throw PigeonError(code: "InAppBrowserManager", message: "Unsupported browser source.", details: nil)
        }

        try presentViewController(webViewController: browser)
    }

    private func presentViewController(webViewController: InAppBrowserWebViewController) throws {
        guard let messenger = messenger, let visibleViewController = UIApplication.shared.visibleViewController else {
            throw PigeonError(code: "InAppBrowserManager", message: "No view controller is available to present the browser.", details: nil)
        }
        webViewController.registerBrowserChannels(messenger: messenger)

        #if SWIFT_PACKAGE
            let storyboard = UIStoryboard(name: InAppBrowserManager.WEBVIEW_STORYBOARD, bundle: Bundle.module)
        #else
            let storyboard = UIStoryboard(name: InAppBrowserManager.WEBVIEW_STORYBOARD, bundle: Bundle(for: InAppWebViewFlutterPlugin.self))
        #endif
        let navController = storyboard.instantiateViewController(withIdentifier: InAppBrowserManager.NAV_STORYBOARD_CONTROLLER_ID) as! InAppBrowserNavigationController
        webViewController.edgesForExtendedLayout = []
        navController.pushViewController(webViewController, animated: false)
        webViewController.prepareNavigationControllerBeforeViewWillAppear()
        
        if let popover = webViewController.popoverPresentationController {
            let sourceView = visibleViewController.view ?? UIView()

            popover.sourceRect = CGRect(x: sourceView.bounds.midX, y: sourceView.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
            popover.sourceView = sourceView
        }

        navControllers[webViewController.id] = navController
        if let browserSettings = webViewController.browserSettings, browserSettings.hidden {
            webViewController.loadViewIfNeeded()
        } else {
            visibleViewController.present(navController, animated: true)
        }
    }

    func openWithSystemBrowser(url: String) throws {
        guard let absoluteURL = URL(string: url)?.absoluteURL, UIApplication.shared.canOpenURL(absoluteURL) else {
            throw PigeonError(code: "InAppBrowserManager", message: url + " cannot be opened!", details: nil)
        }
        UIApplication.shared.open(absoluteURL)
    }

    public func dispose() {
        if let messenger = messenger {
            InAppBrowserManagerHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
            self.messenger = nil
        }
        let navControllersValues = navControllers.values
        navControllersValues.forEach { (navController: InAppBrowserNavigationController?) in
            navController?.dismiss(animated: false)
            (navController?.topViewController as? InAppBrowserWebViewController)?.dispose()
        }
        navControllers.removeAll()
        plugin = nil
    }
    
    deinit {
        dispose()
    }
}
