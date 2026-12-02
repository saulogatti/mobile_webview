//
//  PullToRefreshChannelDelegate.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 05/05/22.
//

import Foundation
import UIKit
import Flutter

final class PullToRefreshChannelDelegate: PullToRefreshHostApi {
    private weak var control: PullToRefreshControl?
    private var messenger: FlutterBinaryMessenger?
    private let suffix: String
    private let events: PullToRefreshFlutterApi

    init(control: PullToRefreshControl, messenger: FlutterBinaryMessenger, suffix: String) {
        self.control = control
        self.messenger = messenger
        self.suffix = suffix
        events = PullToRefreshFlutterApi(binaryMessenger: messenger, messageChannelSuffix: suffix)
        PullToRefreshHostApiSetup.setUp(binaryMessenger: messenger, api: self, messageChannelSuffix: suffix)
    }

    func setEnabled(enabled: Bool) {
        if enabled {
            control?.delegate?.enablePullToRefresh()
        } else {
            control?.delegate?.disablePullToRefresh()
        }
    }

    func isEnabled() -> Bool {
        control?.delegate?.isPullToRefreshEnabled() ?? false
    }

    func setRefreshing(refreshing: Bool) {
        if refreshing {
            control?.beginRefreshing()
        } else {
            control?.endRefreshing()
        }
    }

    func isRefreshing() -> Bool {
        control?.isRefreshing ?? false
    }

    func setColor(color: String) {
        control?.tintColor = UIColor(hexString: color)
    }

    func setBackgroundColor(color: String) {
        control?.backgroundColor = UIColor(hexString: color)
    }

    func setStyledTitle(attributedTitle: [String: Any?]) {
        control?.attributedTitle = NSAttributedString.fromMap(map: attributedTitle)
    }

    func onRefresh() {
        events.onRefresh { _ in }
    }

    func dispose() {
        guard let messenger = messenger else { return }
        PullToRefreshHostApiSetup.setUp(binaryMessenger: messenger, api: nil, messageChannelSuffix: suffix)
        self.messenger = nil
        control = nil
    }
}
