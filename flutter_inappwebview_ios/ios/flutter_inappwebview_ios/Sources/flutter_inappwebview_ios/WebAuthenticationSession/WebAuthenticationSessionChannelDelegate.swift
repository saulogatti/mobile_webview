//
//  WebAuthenticationSessionChannelDelegate.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 08/05/22.
//

import Flutter
import Foundation

final class WebAuthenticationSessionChannelDelegate: WebAuthenticationSessionHostApi {
    private weak var webAuthenticationSession: WebAuthenticationSession?
    private var messenger: FlutterBinaryMessenger?
    private let suffix: String
    private let events: WebAuthenticationSessionFlutterApi

    init(webAuthenticationSession: WebAuthenticationSession, messenger: FlutterBinaryMessenger, suffix: String) {
        self.webAuthenticationSession = webAuthenticationSession
        self.messenger = messenger
        self.suffix = suffix
        events = WebAuthenticationSessionFlutterApi(binaryMessenger: messenger, messageChannelSuffix: suffix)
        WebAuthenticationSessionHostApiSetup.setUp(binaryMessenger: messenger, api: self, messageChannelSuffix: suffix)
    }

    func canStart() -> Bool {
        webAuthenticationSession?.canStart() ?? false
    }

    func start() -> Bool {
        webAuthenticationSession?.start() ?? false
    }

    func cancel() {
        webAuthenticationSession?.cancel()
    }

    func dispose() {
        webAuthenticationSession?.dispose()
    }

    func onComplete(url: URL?, errorCode: Int?) {
        events.onComplete(callbackUrl: url?.absoluteString, errorCode: errorCode.map { Int64($0) }) { _ in }
    }

    func unregister() {
        guard let messenger = messenger else { return }
        WebAuthenticationSessionHostApiSetup.setUp(binaryMessenger: messenger, api: nil, messageChannelSuffix: suffix)
        self.messenger = nil
        webAuthenticationSession = nil
    }
}
