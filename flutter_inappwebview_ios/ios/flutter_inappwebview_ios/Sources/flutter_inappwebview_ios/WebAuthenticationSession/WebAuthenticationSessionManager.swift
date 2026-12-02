//
//  WebAuthenticationSessionManager.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 08/05/22.
//

import Flutter
import Foundation

public class WebAuthenticationSessionManager: NSObject, Disposable, WebAuthenticationSessionManagerHostApi {
    private var messenger: FlutterBinaryMessenger?
    private var sessions: [String: WebAuthenticationSession] = [:]

    convenience init(plugin: InAppWebViewFlutterPlugin) {
        self.init(messenger: plugin.registrar.messenger())
    }

    init(messenger: FlutterBinaryMessenger) {
        super.init()
        self.messenger = messenger
        WebAuthenticationSessionManagerHostApiSetup.setUp(binaryMessenger: messenger, api: self)
    }

    func create(request: WebAuthenticationSessionRequest) throws {
        guard let messenger = messenger else {
            throw sessionError("WebAuthenticationSession is not available!")
        }
        let id = request.id
        guard sessions[id] == nil else {
            throw sessionError("The authentication session already exists.")
        }
        guard let url = URL(string: request.url)?.absoluteURL,
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              let host = url.host, !host.isEmpty else {
            throw sessionError("WebAuthenticationSession requires an HTTP or HTTPS URL.")
        }

        let settings = WebAuthenticationSessionSettings()
        settings.prefersEphemeralWebBrowserSession = request.prefersEphemeralWebBrowserSession
        sessions[id] = WebAuthenticationSession(
            messenger: messenger,
            id: id,
            url: url,
            callbackURLScheme: request.callbackUrlScheme,
            settings: settings,
            onDispose: { [weak self] in self?.sessions.removeValue(forKey: id) }
        )
    }

    func isAvailable() -> Bool { true }

    private func sessionError(_ message: String) -> PigeonError {
        PigeonError(code: "WebAuthenticationSessionManager", message: message, details: nil)
    }

    public func dispose() {
        if let messenger = messenger {
            WebAuthenticationSessionManagerHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
            self.messenger = nil
        }
        let activeSessions = Array(sessions.values)
        sessions.removeAll()
        activeSessions.forEach { $0.dispose() }
    }

    deinit {
        dispose()
    }
}
