//
//  SafariViewControllerChannelDelegate.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 05/05/22.
//

import Flutter
import Foundation

final class SafariViewControllerChannelDelegate: SafariBrowserHostApi {
    private weak var safariViewController: SafariViewController?
    private var messenger: FlutterBinaryMessenger?
    private let suffix: String
    private let events: SafariBrowserFlutterApi

    init(safariViewController: SafariViewController, messenger: FlutterBinaryMessenger, suffix: String) {
        self.safariViewController = safariViewController
        self.messenger = messenger
        self.suffix = suffix
        events = SafariBrowserFlutterApi(binaryMessenger: messenger, messageChannelSuffix: suffix)
        SafariBrowserHostApiSetup.setUp(binaryMessenger: messenger, api: self, messageChannelSuffix: suffix)
    }

    func close(completion: @escaping (Result<Void, Error>) -> Void) {
        guard let safariViewController = safariViewController else { return completion(.success(())) }
        safariViewController.close { completion(.success(())) }
    }

    func onOpened() {
        events.onOpened { _ in }
    }

    func onCompletedInitialLoad(didLoadSuccessfully: Bool) {
        events.onCompletedInitialLoad(didLoadSuccessfully: didLoadSuccessfully) { _ in }
    }

    func onInitialLoadDidRedirect(url: URL) {
        events.onInitialLoadDidRedirect(url: url.absoluteString) { _ in }
    }

    func onWillOpenInBrowser() {
        events.onWillOpenInBrowser { _ in }
    }

    func onClosed() {
        events.onClosed { _ in }
    }

    func onItemActionPerform(id: Int64, url: URL, title: String?) {
        events.onItemActionPerform(id: id, url: url.absoluteString, title: title) { _ in }
    }

    func unregister() {
        guard let messenger = messenger else { return }
        SafariBrowserHostApiSetup.setUp(binaryMessenger: messenger, api: nil, messageChannelSuffix: suffix)
        self.messenger = nil
        safariViewController = nil
    }
}
