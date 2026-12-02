//
//  HeadlessWebViewChannelDelegate.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 05/05/22.
//

import Foundation
import Flutter

final class HeadlessWebViewChannelDelegate: HeadlessWebViewHostApi {
    private weak var headlessWebView: HeadlessInAppWebView?
    private var messenger: FlutterBinaryMessenger?
    private let suffix: String
    private let events: HeadlessWebViewFlutterApi

    init(headlessWebView: HeadlessInAppWebView, messenger: FlutterBinaryMessenger, suffix: String) {
        self.headlessWebView = headlessWebView
        self.messenger = messenger
        self.suffix = suffix
        events = HeadlessWebViewFlutterApi(binaryMessenger: messenger, messageChannelSuffix: suffix)
        HeadlessWebViewHostApiSetup.setUp(binaryMessenger: messenger, api: self, messageChannelSuffix: suffix)
    }

    func dispose() {
        headlessWebView?.dispose()
    }

    func setSize(size: HeadlessWebViewSize) {
        headlessWebView?.setSize(size: Size2D(width: size.width, height: size.height))
    }

    func getSize() -> HeadlessWebViewSize? {
        headlessWebView?.getSize().map { HeadlessWebViewSize(width: $0.width, height: $0.height) }
    }

    func onWebViewCreated() {
        events.onWebViewCreated { _ in }
    }

    func unregister() {
        guard let messenger = messenger else { return }
        HeadlessWebViewHostApiSetup.setUp(binaryMessenger: messenger, api: nil, messageChannelSuffix: suffix)
        self.messenger = nil
        headlessWebView = nil
    }
}
