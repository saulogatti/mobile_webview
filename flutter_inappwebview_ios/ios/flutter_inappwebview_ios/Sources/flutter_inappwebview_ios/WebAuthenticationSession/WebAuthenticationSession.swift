//
//  WebAuthenticationSession.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 08/05/22.
//

import AuthenticationServices
import Flutter
import Foundation
import UIKit

public class WebAuthenticationSession: NSObject, ASWebAuthenticationPresentationContextProviding, Disposable {
    static let METHOD_CHANNEL_NAME_PREFIX = "com.pichillilorenzo/flutter_webauthenticationsession_"

    private enum State { case ready, started, finished }
    private var state: State = .ready
    private(set) var session: ASWebAuthenticationSession?
    private var channelDelegate: WebAuthenticationSessionChannelDelegate?
    private var onDispose: (() -> Void)?

    init(
        messenger: FlutterBinaryMessenger,
        id: String,
        url: URL,
        callbackURLScheme: String?,
        settings: WebAuthenticationSessionSettings,
        onDispose: @escaping () -> Void
    ) {
        self.onDispose = onDispose
        super.init()
        let session = ASWebAuthenticationSession(url: url, callbackURLScheme: callbackURLScheme) { [weak self] url, error in
            let errorCode = error.map { ($0 as NSError).code }
            if Thread.isMainThread {
                self?.finish(url: url, errorCode: errorCode)
            } else {
                DispatchQueue.main.async { [weak self] in
                    self?.finish(url: url, errorCode: errorCode)
                }
            }
        }
        session.presentationContextProvider = self
        session.prefersEphemeralWebBrowserSession = settings.prefersEphemeralWebBrowserSession
        self.session = session
        channelDelegate = WebAuthenticationSessionChannelDelegate(
            webAuthenticationSession: self,
            messenger: messenger,
            suffix: Self.METHOD_CHANNEL_NAME_PREFIX + id
        )
    }

    public func canStart() -> Bool {
        state == .ready && (session?.canStart ?? false)
    }

    public func start() -> Bool {
        guard state == .ready, let session = session else { return false }
        state = .started
        let didStart = session.start()
        if !didStart && state == .started { state = .ready }
        return didStart
    }

    public func cancel() {
        guard state != .finished, let session = session else { return }
        let wasStarted = state == .started
        session.cancel()
        if wasStarted {
            // AuthenticationServices can dismiss an app-canceled session without calling its completion.
            finish(url: nil, errorCode: ASWebAuthenticationSessionError.canceledLogin.rawValue)
        } else {
            state = .finished
        }
    }

    private func finish(url: URL?, errorCode: Int?) {
        guard state != .finished else { return }
        state = .finished
        channelDelegate?.onComplete(url: url, errorCode: errorCode)
    }

    public func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.windows.first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }

    public func dispose() {
        state = .finished
        channelDelegate?.unregister()
        channelDelegate = nil
        let activeSession = session
        session = nil
        activeSession?.cancel()
        let removeSession = onDispose
        onDispose = nil
        removeSession?()
    }

    deinit {
        dispose()
    }
}
