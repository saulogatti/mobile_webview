//
//  ChromeSafariBrowserManager.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 18/12/2019.
//

import Flutter
import Foundation
import SafariServices
import UIKit

public class ChromeSafariBrowserManager: NSObject, Disposable, SafariBrowserManagerHostApi {
    private var messenger: FlutterBinaryMessenger?
    private var browsers: [String: SafariViewController] = [:]
    private var prewarmingTokens: [String: SFSafariViewController.PrewarmingToken] = [:]

    init(plugin: InAppWebViewFlutterPlugin) {
        let messenger = plugin.registrar.messenger()
        super.init()
        self.messenger = messenger
        SafariBrowserManagerHostApiSetup.setUp(binaryMessenger: messenger, api: self)
    }

    func open(request: SafariBrowserOpenRequest, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let messenger = messenger,
              let presenter = UIApplication.shared.visibleViewController,
              presenter.viewIfLoaded?.window != nil,
              !presenter.isBeingDismissed else {
            return completion(.failure(browserError("SafariViewController is not available!")))
        }
        guard browsers[request.id] == nil else {
            return completion(.failure(browserError("The browser is already open.")))
        }
        guard let url = URL(string: request.url)?.absoluteURL,
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              let host = url.host, !host.isEmpty else {
            return completion(.failure(browserError("SafariViewController requires an HTTP or HTTPS URL.")))
        }

        let settings = SafariBrowserSettings().parse(settings: request.settings)
        let id = request.id
        let safari = SafariViewController(
            messenger: messenger,
            id: id,
            url: url,
            menuItems: request.menuItems,
            safariSettings: settings,
            onDispose: { [weak self] in self?.browsers.removeValue(forKey: id) }
        )
        safari.prepareSafariBrowser()
        browsers[id] = safari
        presenter.present(safari, animated: true) {
            completion(.success(()))
        }
    }

    private func browserError(_ message: String) -> PigeonError {
        PigeonError(code: "ChromeSafariBrowserManager", message: message, details: nil)
    }

    func isAvailable() -> Bool { true }

    func clearWebsiteData(completion: @escaping (Result<Void, Error>) -> Void) {
        SFSafariViewController.DataStore.default.clearWebsiteData {
            completion(.success(()))
        }
    }

    func prewarmConnections(urls: [String]) -> String {
        let id = UUID().uuidString
        prewarmingTokens[id] = SFSafariViewController.prewarmConnections(to: urls.compactMap { URL(string: $0) })
        return id
    }

    func invalidatePrewarmingToken(tokenId: String) {
        prewarmingTokens.removeValue(forKey: tokenId)?.invalidate()
    }

    public func dispose() {
        if let messenger = messenger {
            SafariBrowserManagerHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
            self.messenger = nil
        }
        let activeBrowsers = Array(browsers.values)
        browsers.removeAll()
        for browser in activeBrowsers {
            browser.dispose()
            browser.dismiss(animated: false)
        }
        prewarmingTokens.values.forEach { $0.invalidate() }
        prewarmingTokens.removeAll()
    }

    deinit {
        dispose()
    }
}
