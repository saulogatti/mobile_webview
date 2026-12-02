//
//  InAppBrowserChannelDelegate.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 05/05/22.
//

import Foundation
import Flutter

final class InAppBrowserChannelDelegate: InAppBrowserHostApi, Disposable {
    private weak var browser: InAppBrowserWebViewController?
    private let suffix: String
    private let events: InAppBrowserFlutterApi
    private var messenger: FlutterBinaryMessenger?

    init(browser: InAppBrowserWebViewController, messenger: FlutterBinaryMessenger, suffix: String) {
        self.browser = browser
        self.suffix = suffix
        self.messenger = messenger
        events = InAppBrowserFlutterApi(binaryMessenger: messenger, messageChannelSuffix: suffix)
        InAppBrowserHostApiSetup.setUp(binaryMessenger: messenger, api: self, messageChannelSuffix: suffix)
    }

    func close(completion: @escaping (Result<Void, Error>) -> Void) {
        guard let browser = browser else { return completion(.success(())) }
        browser.close(completion: { completion(.success(())) })
    }

    func show(completion: @escaping (Result<Void, Error>) -> Void) {
        guard let browser = browser else { return completion(.success(())) }
        browser.show { completion(.success(())) }
    }

    func hide(completion: @escaping (Result<Void, Error>) -> Void) {
        guard let browser = browser else { return completion(.success(())) }
        browser.hide { completion(.success(())) }
    }

    func isHidden() -> Bool {
        browser?.isHidden ?? false
    }

    func onBrowserCreated() {
        events.onBrowserCreated { _ in }
    }

    func onMenuItemClicked(menuItem: InAppBrowserMenuItem) {
        events.onMenuItemClicked(id: menuItem.id) { _ in }
    }

    func onExit() {
        events.onExit { _ in }
    }

    func dispose() {
        guard let messenger = messenger else { return }
        InAppBrowserHostApiSetup.setUp(binaryMessenger: messenger, api: nil, messageChannelSuffix: suffix)
        self.messenger = nil
        browser = nil
    }
}
