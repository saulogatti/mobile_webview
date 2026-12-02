//
//  ProxyManager.swift
//  flutter_inappwebview
//

import Foundation
import WebKit
import Network
import Flutter

public final class ProxyManager: ProxyControllerHostApi, Disposable {
    private var messenger: FlutterBinaryMessenger?
    private let defaultStore: WKWebsiteDataStore
    private let attachedStores = NSHashTable<WKWebsiteDataStore>.weakObjects()
    private var activeConfigurations: [ProxyConfiguration]?

    init(messenger: FlutterBinaryMessenger, defaultStore: WKWebsiteDataStore = .default()) {
        self.messenger = messenger
        self.defaultStore = defaultStore
        ProxyControllerHostApiSetup.setUp(binaryMessenger: messenger, api: self)
    }

    func attach(to store: WKWebsiteDataStore) {
        guard store !== defaultStore, !attachedStores.contains(store) else { return }
        attachedStores.add(store)
        if let configurations = activeConfigurations {
            store.proxyConfigurations = configurations
        }
    }

    func setProxyOverride(rules: [ProxyOverrideRule]) {
        apply(rules.compactMap { $0.proxyConfiguration })
    }

    func clearProxyOverride() {
        apply([])
    }

    private func apply(_ configurations: [ProxyConfiguration]) {
        activeConfigurations = configurations
        defaultStore.proxyConfigurations = configurations
        for store in attachedStores.allObjects {
            store.proxyConfigurations = configurations
        }
    }

    public func dispose() {
        guard let messenger = messenger else { return }
        ProxyControllerHostApiSetup.setUp(binaryMessenger: messenger, api: nil)
        self.messenger = nil
    }
}

private extension ProxyOverrideRule {
    var proxyConfiguration: ProxyConfiguration? {
        guard let endpointURL = URL(string: url.contains("://") ? url : "http://" + url),
              let host = endpointURL.host,
              let portNumber = UInt16(exactly: endpointURL.port ?? 80),
              let port = NWEndpoint.Port(rawValue: portNumber) else {
            return nil
        }

        let endpoint = NWEndpoint.hostPort(host: NWEndpoint.Host(host), port: port)
        var configuration: ProxyConfiguration
        let relayHops = [relayHop1, relayHop2].compactMap { $0 }
        if !relayHops.isEmpty {
            let hops = relayHops.compactMap { $0.relayHop }
            guard !hops.isEmpty else { return nil }
            configuration = ProxyConfiguration(relayHops: hops)
        } else {
            let scheme = endpointURL.scheme?.lowercased()
            configuration = scheme == "socks5"
                ? ProxyConfiguration(socksv5Proxy: endpoint)
                : ProxyConfiguration(httpCONNECTProxy: endpoint, tlsOptions: scheme == "https" ? .init() : nil)
        }

        if let allowFailover = allowFailover {
            configuration.allowFailover = allowFailover
        }
        if let excludedDomains = excludedDomains {
            configuration.excludedDomains = excludedDomains
        }
        if let matchDomains = matchDomains {
            configuration.matchDomains = matchDomains
        }
        if let username = username, let password = password {
            configuration.applyCredential(username: username, password: password)
        }
        return configuration
    }
}

private extension ProxyOverrideRelayHop {
    var relayHop: ProxyConfiguration.RelayHop? {
        let http2 = http2RelayEndpoint.flatMap { URL(string: $0) }.map(NWEndpoint.url)
        let headers = additionalHTTPHeaders ?? [:]
        if let http3 = http3RelayEndpoint.flatMap({ URL(string: $0) }) {
            return ProxyConfiguration.RelayHop(
                http3RelayEndpoint: .url(http3),
                http2RelayEndpoint: http2,
                additionalHTTPHeaderFields: headers
            )
        }
        return http2.map {
            ProxyConfiguration.RelayHop(http2RelayEndpoint: $0, additionalHTTPHeaderFields: headers)
        }
    }
}
