//
//  CredentialDatabase.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 29/10/2019.
//

import Foundation
import Flutter

public final class CredentialDatabase: HttpAuthCredentialDatabaseHostApi, Disposable {
    static let credentialStore = URLCredentialStorage.shared

    static func savedCredential(for protectionSpace: URLProtectionSpace) -> URLCredential? {
        credentialStore.defaultCredential(for: protectionSpace)
            ?? credentialStore.credentials(for: protectionSpace)?.values.first
    }

    private let store: URLCredentialStorage
    private var messenger: FlutterBinaryMessenger?

    init(messenger: FlutterBinaryMessenger, store: URLCredentialStorage = .shared) {
        self.messenger = messenger
        self.store = store
        HttpAuthCredentialDatabaseHostApiSetup.setUp(binaryMessenger: messenger, api: self)
    }

    func getAllAuthCredentials() -> [HttpAuthCredentialGroup] {
        store.allCredentials.compactMap { space, credentials in
            guard !credentials.isEmpty else { return nil }
            return HttpAuthCredentialGroup(
                protectionSpace: space.pigeonValue,
                credentials: credentials.values.map(\.pigeonValue)
            )
        }
    }

    func getHttpAuthCredentials(space: HttpAuthProtectionSpaceKey) -> [WebViewAuthCredential] {
        store.allCredentials.first { space.matches($0.key) }?.value.values.map(\.pigeonValue) ?? []
    }

    func setHttpAuthCredential(space: HttpAuthProtectionSpaceKey, username: String, password: String) {
        let credential = URLCredential(user: username, password: password, persistence: .permanent)
        store.set(credential, for: space.basicProtectionSpace)
    }

    func removeHttpAuthCredential(space: HttpAuthProtectionSpaceKey, username: String, password: String) {
        for (nativeSpace, credentials) in store.allCredentials where space.matches(nativeSpace) {
            if let credential = credentials[username], credential.password == password {
                store.remove(credential, for: nativeSpace)
                return
            }
        }
    }

    func removeHttpAuthCredentials(space: HttpAuthProtectionSpaceKey) {
        guard let (nativeSpace, credentials) = store.allCredentials.first(where: { space.matches($0.key) }) else {
            return
        }
        for credential in credentials.values where credential.user != nil && credential.password != nil {
            store.remove(credential, for: nativeSpace)
        }
    }

    func clearAllAuthCredentials() {
        for (space, credentials) in store.allCredentials {
            for credential in credentials.values {
                store.remove(credential, for: space)
            }
        }
    }

    public func dispose() {
        guard let messenger = messenger else { return }
        HttpAuthCredentialDatabaseHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
        self.messenger = nil
    }
}

private extension HttpAuthProtectionSpaceKey {
    var normalizedRealm: String? { realm?.isEmpty == false ? realm : nil }

    func matches(_ space: URLProtectionSpace) -> Bool {
        space.host == host && space.port == Int(port) && space.protocol == protocolName && space.realm == normalizedRealm
    }

    var basicProtectionSpace: URLProtectionSpace {
        URLProtectionSpace(
            host: host,
            port: Int(port),
            protocol: protocolName,
            realm: normalizedRealm,
            authenticationMethod: NSURLAuthenticationMethodHTTPBasic
        )
    }
}
