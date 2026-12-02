//
//  MyWebStorageManager.swift
//  connectivity
//
//  Created by Lorenzo Pichilli on 16/12/2019.
//

import Foundation
import WebKit
import Flutter

public final class MyWebStorageManager: WebStorageManagerHostApi, Disposable {
    private var messenger: FlutterBinaryMessenger?
    private let dataStore: WKWebsiteDataStore

    init(messenger: FlutterBinaryMessenger, dataStore: WKWebsiteDataStore = .default()) {
        self.messenger = messenger
        self.dataStore = dataStore
        WebStorageManagerHostApiSetup.setUp(binaryMessenger: messenger, api: self)
    }

    func fetchDataRecords(
        dataTypes: [String],
        completion: @escaping (Result<[WebStorageDataRecord], Error>) -> Void
    ) {
        dataStore.fetchDataRecords(ofTypes: Set(dataTypes)) { records in
            completion(.success(records.map { record in
                WebStorageDataRecord(displayName: record.displayName, dataTypes: Array(record.dataTypes))
            }))
        }
    }

    func removeDataFor(
        dataTypes: [String],
        displayNames: [String],
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let dataStore = self.dataStore
        let types = Set(dataTypes)
        let names = Set(displayNames)
        dataStore.fetchDataRecords(ofTypes: types) { records in
            let selected = records.filter { names.contains($0.displayName) }
            dataStore.removeData(ofTypes: types, for: selected) {
                completion(.success(()))
            }
        }
    }

    func removeDataModifiedSince(
        dataTypes: [String],
        timestampMilliseconds: Int64,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let date = Date(timeIntervalSince1970: TimeInterval(timestampMilliseconds) / 1_000)
        dataStore.removeData(ofTypes: Set(dataTypes), modifiedSince: date) {
            completion(.success(()))
        }
    }

    public func dispose() {
        guard let messenger = messenger else { return }
        WebStorageManagerHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
        self.messenger = nil
    }
}
