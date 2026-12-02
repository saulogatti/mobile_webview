//
//  PrintJobChannelDelegate.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 09/05/22.
//

import Foundation
import Flutter

final class PrintJobChannelDelegate: PrintJobHostApi {
    private weak var controller: PrintJobController?
    private var messenger: FlutterBinaryMessenger?
    private let suffix: String
    private let events: PrintJobFlutterApi

    init(controller: PrintJobController, messenger: FlutterBinaryMessenger, suffix: String) {
        self.controller = controller
        self.messenger = messenger
        self.suffix = suffix
        events = PrintJobFlutterApi(binaryMessenger: messenger, messageChannelSuffix: suffix)
        PrintJobHostApiSetup.setUp(binaryMessenger: messenger, api: self, messageChannelSuffix: suffix)
    }

    func dismiss(animated: Bool) {
        controller?.dismiss(animated: animated)
    }

    func getInfo() -> [String: Any?]? {
        return controller?.getInfo()?.toMap()
    }

    func dispose() {
        controller?.dispose()
    }

    func onComplete(completed: Bool, error: Error?) {
        events.onComplete(completed: completed, error: error?.localizedDescription) { _ in }
    }

    func unregister() {
        guard let messenger = messenger else { return }
        PrintJobHostApiSetup.setUp(binaryMessenger: messenger, api: nil, messageChannelSuffix: suffix)
        self.messenger = nil
        controller = nil
    }
}
