//
//  MyCookieManager.swift
//  flutter_inappwebview
//
//  Created by Lorenzo on 26/10/18.
//

import Foundation
import WebKit
import Flutter

public final class MyCookieManager: CookieManagerHostApi, Disposable {
    private var messenger: FlutterBinaryMessenger?
    private let dataStore: WKWebsiteDataStore

    init(messenger: FlutterBinaryMessenger, dataStore: WKWebsiteDataStore = .default()) {
        self.messenger = messenger
        self.dataStore = dataStore
        CookieManagerHostApiSetup.setUp(binaryMessenger: messenger, api: self)
    }

    func setCookie(request: CookieWriteRequest, completion: @escaping (Result<Bool, Error>) -> Void) {
        var properties: [HTTPCookiePropertyKey: Any] = [
            .originURL: request.url,
            .name: request.name,
            .value: request.value,
            .path: request.path,
        ]
        if let domain = request.domain {
            properties[.domain] = domain
        }
        if let timestamp = request.expiresDateMilliseconds {
            properties[.expires] = Date(timeIntervalSince1970: TimeInterval(timestamp) / 1_000)
        }
        if let maxAge = request.maxAge {
            properties[.maximumAge] = String(maxAge)
        }
        if request.isSecure == true {
            properties[.secure] = "TRUE"
        }
        if request.isHttpOnly == true {
            properties[.init("HttpOnly")] = "YES"
        }
        if let sameSite = request.sameSite {
            let policy: HTTPCookieStringPolicy
            switch sameSite {
            case "Lax": policy = .sameSiteLax
            case "Strict": policy = .sameSiteStrict
            default: policy = HTTPCookieStringPolicy(rawValue: "None")
            }
            properties[.sameSitePolicy] = policy
        }

        guard let cookie = HTTPCookie(properties: properties) else {
            completion(.success(false))
            return
        }
        dataStore.httpCookieStore.setCookie(cookie) {
            completion(.success(true))
        }
    }

    func getCookies(url: String, completion: @escaping (Result<[WebViewCookie], Error>) -> Void) {
        guard let host = URL(string: url)?.host?.lowercased() else {
            completion(.success([]))
            return
        }
        dataStore.httpCookieStore.getAllCookies { cookies in
            let matching = cookies.filter { cookie in
                let domain = cookie.domain.lowercased()
                if domain.hasPrefix(".") {
                    return host == String(domain.dropFirst()) || host.hasSuffix(domain)
                }
                return host == domain
            }
            completion(.success(matching.map(Self.encodeCookie)))
        }
    }

    func getAllCookies(completion: @escaping (Result<[WebViewCookie], Error>) -> Void) {
        dataStore.httpCookieStore.getAllCookies { cookies in
            completion(.success(cookies.map(Self.encodeCookie)))
        }
    }

    private static func encodeCookie(_ cookie: HTTPCookie) -> WebViewCookie {
        WebViewCookie(
            name: cookie.name,
            value: cookie.value,
            domain: cookie.domain,
            path: cookie.path,
            isSessionOnly: cookie.isSessionOnly,
            isSecure: cookie.isSecure,
            isHttpOnly: cookie.isHTTPOnly,
            expiresDateMilliseconds: cookie.expiresDate.map { Int64($0.timeIntervalSince1970 * 1_000) },
            sameSite: cookie.sameSitePolicy?.rawValue.capitalized
        )
    }

    func deleteCookie(
        url: String, name: String, path: String, domain: String?,
        completion: @escaping (Result<Bool, Error>) -> Void
    ) {
        removeCookies(url: url, name: name, path: path, domain: domain, completion: completion)
    }

    func deleteCookies(
        url: String, path: String, domain: String?,
        completion: @escaping (Result<Bool, Error>) -> Void
    ) {
        removeCookies(url: url, name: nil, path: path, domain: domain, completion: completion)
    }

    private func removeCookies(
        url: String, name: String?, path: String, domain: String?,
        completion: @escaping (Result<Bool, Error>) -> Void
    ) {
        guard let targetDomain = domain?.lowercased() ?? URL(string: url)?.host?.lowercased() else {
            completion(.success(name == nil))
            return
        }
        let store = dataStore.httpCookieStore
        store.getAllCookies { cookies in
            let matching = cookies.filter { cookie in
                cookie.domain.lowercased() == targetDomain && cookie.path == path && (name == nil || cookie.name == name)
            }
            let selected = name == nil ? matching[...] : matching.prefix(1)
            let group = DispatchGroup()
            for cookie in selected {
                group.enter()
                store.delete(cookie) { group.leave() }
            }
            group.notify(queue: .main) {
                completion(.success(name == nil || !selected.isEmpty))
            }
        }
    }

    func deleteAllCookies(completion: @escaping (Result<Bool, Error>) -> Void) {
        dataStore.removeData(ofTypes: [WKWebsiteDataTypeCookies], modifiedSince: Date(timeIntervalSince1970: 0)) {
            completion(.success(true))
        }
    }

    public func dispose() {
        guard let messenger = messenger else { return }
        CookieManagerHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
        self.messenger = nil
    }
}
