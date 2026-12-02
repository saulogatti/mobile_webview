//
//  FindInteractionChannelDelegate.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 07/10/22.
//

import Foundation
import Flutter

final class FindInteractionChannelDelegate: FindInteractionHostApi {
    private weak var controller: FindInteractionController?
    private var messenger: FlutterBinaryMessenger?
    private let suffix: String
    private let events: FindInteractionFlutterApi

    init(controller: FindInteractionController, messenger: FlutterBinaryMessenger, suffix: String) {
        self.controller = controller
        self.messenger = messenger
        self.suffix = suffix
        events = FindInteractionFlutterApi(binaryMessenger: messenger, messageChannelSuffix: suffix)
        FindInteractionHostApiSetup.setUp(binaryMessenger: messenger, api: self, messageChannelSuffix: suffix)
    }

    func findAll(find: String?, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let controller = controller else { return completion(.success(())) }
        controller.findAll(find: find, completionHandler: reply(completion))
    }

    func findNext(forward: Bool, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let controller = controller else { return completion(.success(())) }
        controller.findNext(forward: forward, completionHandler: reply(completion))
    }

    func clearMatches(completion: @escaping (Result<Void, Error>) -> Void) {
        guard let controller = controller else { return completion(.success(())) }
        controller.clearMatches(completionHandler: reply(completion))
    }

    private func reply(_ completion: @escaping (Result<Void, Error>) -> Void) -> (Any?, Error?) -> Void {
        { _, error in
            if let error = error {
                completion(.failure(PigeonError(code: "FindInteractionChannelDelegate", message: error.localizedDescription, details: nil)))
            } else {
                completion(.success(()))
            }
        }
    }

    func setSearchText(searchText: String?) {
        controller?.searchText = searchText
    }

    func getSearchText() -> String? {
        controller?.searchText
    }

    func isFindNavigatorVisible() -> Bool {
        controller?.webView?.findInteraction?.isFindNavigatorVisible ?? false
    }

    func updateResultCount() {
        controller?.webView?.findInteraction?.updateResultCount()
    }

    func presentFindNavigator() {
        controller?.presentFindNavigator()
    }

    func dismissFindNavigator() {
        controller?.webView?.findInteraction?.dismissFindNavigator()
    }

    func getActiveFindSession() -> FindInteractionSession? {
        controller?.activeFindSession.map { session in
            FindInteractionSession(
                resultCount: Int64(session.resultCount),
                highlightedResultIndex: Int64(session.highlightedResultIndex),
                searchResultDisplayStyle: Int64(session.searchResultDisplayStyle)
            )
        }
    }

    func onFindResultReceived(activeMatchOrdinal: Int, numberOfMatches: Int, isDoneCounting: Bool) {
        events.onFindResultReceived(
            activeMatchOrdinal: Int64(activeMatchOrdinal),
            numberOfMatches: Int64(numberOfMatches),
            isDoneCounting: isDoneCounting
        ) { _ in }
    }

    func dispose() {
        guard let messenger = messenger else { return }
        FindInteractionHostApiSetup.setUp(binaryMessenger: messenger, api: nil, messageChannelSuffix: suffix)
        self.messenger = nil
        controller = nil
    }
}
