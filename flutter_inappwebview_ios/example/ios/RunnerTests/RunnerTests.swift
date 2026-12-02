import Flutter
import Testing
import UIKit
import WebKit
@testable import flutter_inappwebview_ios

@MainActor
struct RunnerTests {
  @Test func handlersRequireConfiguredOriginAndMainFrame() {
    let settings = InAppWebViewSettings().parse(settings: [
      "javaScriptHandlersForMainFrameOnly": true,
      "javaScriptHandlersOriginAllowList": [#"https://portal\.example"#],
    ])

    #expect(settings.allowsJavaScriptHandler(origin: "https://portal.example", isMainFrame: true))
    #expect(!settings.allowsJavaScriptHandler(origin: "https://portal.example", isMainFrame: false))
    #expect(!settings.allowsJavaScriptHandler(origin: "https://portal.example:8443", isMainFrame: true))
    #expect(!settings.allowsJavaScriptHandler(origin: nil, isMainFrame: true))

    settings.javaScriptHandlersOriginAllowList = ["["]
    #expect(!settings.allowsJavaScriptHandler(origin: "https://portal.example", isMainFrame: true))
  }

  @Test func settingsUpdatesPreserveOmittedNavigationAndBridgePolicies() throws {
    let webView = makeWebView()
    let host = WebViewConfigurationHost(webView: webView)
    webView.settings = InAppWebViewSettings().parse(settings: [
      "useShouldOverrideUrlLoading": true,
      "useOnNavigationResponse": true,
      "javaScriptHandlersForMainFrameOnly": true,
      "javaScriptHandlersOriginAllowList": [#"https://portal\.example"#],
    ])

    try host.setSettings(settings: [
      "isUserInteractionEnabled": false,
      "useShouldOverrideUrlLoading": NSNull(),
      "javaScriptHandlersOriginAllowList": NSNull(),
    ])

    #expect(!webView.isUserInteractionEnabled)
    #expect(webView.settings?.useShouldOverrideUrlLoading == true)
    #expect(webView.settings?.useOnNavigationResponse == true)
    #expect(webView.settings?.javaScriptHandlersForMainFrameOnly == true)
    #expect(webView.settings?.allowsJavaScriptHandler(origin: "https://portal.example", isMainFrame: true) == true)

    try host.setSettings(settings: ["useShouldOverrideUrlLoading": false])
    #expect(webView.settings?.useShouldOverrideUrlLoading == false)
  }

  @Test func navigationRequiresDecisionOnlyWhenPolicyIsEnabled() {
    let webView = makeWebView()
    let settings = InAppWebViewSettings()
    webView.settings = settings
    var policies: [WKNavigationActionPolicy] = []

    settings.useShouldOverrideUrlLoading = true
    webView.webView(webView, decidePolicyFor: WKNavigationAction()) { policies.append($0) }

    settings.useShouldOverrideUrlLoading = false
    webView.webView(webView, decidePolicyFor: WKNavigationAction()) { policies.append($0) }

    #expect(policies == [.cancel, .allow])
  }

  @Test func loadingRequestPreservesFoundationDefaultsAndExplicitValues() throws {
    let url = try #require(URL(string: "https://portal.example/navigation"))
    let defaults = URLRequest(url: url)
    let implicit = URLRequest(fromNavigationRequest: WebViewNavigationRequest(url: url.absoluteString))

    #expect(implicit.httpMethod == defaults.httpMethod)
    #expect(implicit.allowsCellularAccess == defaults.allowsCellularAccess)
    #expect(implicit.allowsConstrainedNetworkAccess == defaults.allowsConstrainedNetworkAccess)
    #expect(implicit.allowsExpensiveNetworkAccess == defaults.allowsExpensiveNetworkAccess)
    #expect(implicit.httpShouldHandleCookies == defaults.httpShouldHandleCookies)
    #expect(implicit.httpShouldUsePipelining == defaults.httpShouldUsePipelining)
    #expect(implicit.timeoutInterval == defaults.timeoutInterval)
    #expect(implicit.assumesHTTP3Capable == defaults.assumesHTTP3Capable)

    var pipelined = defaults
    pipelined.httpShouldUsePipelining = true
    let explicitPipeline = URLRequest(fromNavigationRequest: WebViewNavigationRequest(
      url: url.absoluteString, httpShouldUsePipelining: true
    ))
    #expect(explicitPipeline.httpShouldUsePipelining == pipelined.httpShouldUsePipelining)

    let data = Data([0, 42, 255])
    let explicit = URLRequest(fromNavigationRequest: WebViewNavigationRequest(
      url: url.absoluteString,
      method: "POST",
      headers: ["X-Navigation": "typed"],
      body: FlutterStandardTypedData(bytes: data),
      allowsCellularAccess: false,
      allowsConstrainedNetworkAccess: false,
      allowsExpensiveNetworkAccess: false,
      cachePolicy: -1,
      httpShouldHandleCookies: false,
      networkServiceType: -1,
      timeoutInterval: 12.5,
      mainDocumentUrl: "http://[",
      assumesHttp3Capable: true,
      attribution: -1
    ))

    #expect(explicit.url == url)
    #expect(explicit.httpMethod == "POST")
    #expect(explicit.value(forHTTPHeaderField: "X-Navigation") == "typed")
    #expect(explicit.httpBody == data)
    #expect(!explicit.allowsCellularAccess)
    #expect(!explicit.allowsConstrainedNetworkAccess)
    #expect(!explicit.allowsExpensiveNetworkAccess)
    #expect(!explicit.httpShouldHandleCookies)
    #expect(explicit.timeoutInterval == 12.5)
    #expect(explicit.assumesHTTP3Capable)
    #expect(explicit.cachePolicy == defaults.cachePolicy)
    #expect(explicit.networkServiceType == defaults.networkServiceType)
    #expect(explicit.attribution == defaults.attribution)
    #expect(explicit.mainDocumentURL == nil)
  }

  @Test func webViewHostChannelsFollowDelegateLifecycle() {
    let webView = makeWebView()
    let messenger = TestBinaryMessenger()
    let suffix = "navigation-host-test"
    let delegate = WebViewChannelDelegate(webView: webView, channelName: suffix, binaryMessenger: messenger)
    let hostMethods = [
      "WebViewNavigationHostApi": 22,
      "WebViewConfigurationHostApi": 4,
      "WebViewViewportHostApi": 10,
      "WebViewOperationsHostApi": 29,
    ]

    for (api, expectedCount) in hostMethods {
      let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.\(api)."
      let registered = messenger.registeredChannels.filter { $0.hasPrefix(prefix) }
      #expect(registered.count == expectedCount)
      #expect(registered.allSatisfy { $0.hasSuffix("." + suffix) })
    }

    delegate.dispose()
    for api in hostMethods.keys {
      let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.\(api)."
      #expect(!messenger.registeredChannels.contains { $0.hasPrefix(prefix) })
    }
  }

  @Test func inAppBrowserRegistersCommandsAndSendsTypedEventsUntilExit() throws {
    let browser = InAppBrowserWebViewController()
    browser.id = "browser-test"
    let messenger = TestBinaryMessenger()
    let suffix = "com.pichillilorenzo/flutter_inappbrowser_browser-test"
    let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.InAppBrowser"
    browser.registerBrowserChannels(messenger: messenger)
    let bridge = try #require(browser.channelDelegate)
    #expect(messenger.registeredChannels == Set(["close", "show", "hide", "isHidden"].map {
      "\(prefix)HostApi.\($0).\(suffix)"
    }))
    bridge.onBrowserCreated()
    #expect(messenger.lastChannel == "\(prefix)FlutterApi.onBrowserCreated.\(suffix)")

    let menuID: Int64 = 9_007_199_254_740_993
    let menuItem = InAppBrowserMenuItem(id: menuID, title: "Fixture", order: nil, icon: nil, iconColor: nil, showAsAction: true)
    bridge.onMenuItemClicked(menuItem: menuItem)
    #expect(messenger.lastChannel == "\(prefix)FlutterApi.onMenuItemClicked.\(suffix)")
    let arguments = WebMessageApiPigeonCodec.shared.decode(messenger.lastMessage) as? [Any?]
    #expect(arguments?.first as? Int64 == menuID)

    browser.dispose()
    #expect(messenger.registeredChannels.isEmpty)
    #expect(messenger.lastChannel == "\(prefix)FlutterApi.onExit.\(suffix)")
    browser.dispose()
    #expect(messenger.sentMessageCount == 3)
  }

  @Test func safariDeliversTypedDelegateEventsAndReleasesItsCloseChannel() throws {
    let messenger = TestBinaryMessenger()
    let url = try #require(URL(string: "http://127.0.0.1/safari"))
    let menuID: Int64 = 9_007_199_254_740_993
    var disposed = 0
    let safari = SafariViewController(
      messenger: messenger,
      id: "safari-test",
      url: url,
      menuItems: [SafariBrowserMenuItem(id: menuID, label: "Safari fixture")],
      safariSettings: SafariBrowserSettings(),
      onDispose: { disposed += 1 }
    )
    let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.SafariBrowser"
    let suffix = "com.pichillilorenzo/flutter_chromesafaribrowser_safari-test"
    #expect(messenger.registeredChannels == ["\(prefix)HostApi.close.\(suffix)"])

    safari.safariViewController(safari, initialLoadDidRedirectTo: url)
    #expect(messenger.lastChannel == "\(prefix)FlutterApi.onInitialLoadDidRedirect.\(suffix)")
    let redirect = WebMessageApiPigeonCodec.shared.decode(messenger.lastMessage) as? [Any?]
    #expect(redirect?.first as? String == url.absoluteString)

    safari.safariViewController(safari, didCompleteInitialLoad: false)
    #expect(messenger.lastChannel == "\(prefix)FlutterApi.onCompletedInitialLoad.\(suffix)")
    let load = WebMessageApiPigeonCodec.shared.decode(messenger.lastMessage) as? [Any?]
    #expect(load?.first as? Bool == false)

    safari.safariViewControllerWillOpenInBrowser(safari)
    #expect(messenger.lastChannel == "\(prefix)FlutterApi.onWillOpenInBrowser.\(suffix)")

    let activity = try #require(safari.safariViewController(safari, activityItemsFor: url, title: nil).first)
    activity.perform()
    #expect(messenger.lastChannel == "\(prefix)FlutterApi.onItemActionPerform.\(suffix)")
    let action = try #require(WebMessageApiPigeonCodec.shared.decode(messenger.lastMessage) as? [Any?])
    #expect(action[0] as? Int64 == menuID)
    #expect(action[1] as? String == url.absoluteString)
    #expect(action[2] == nil || action[2] is NSNull)

    safari.safariViewControllerDidFinish(safari)
    #expect(messenger.registeredChannels.isEmpty)
    #expect(messenger.lastChannel == "\(prefix)FlutterApi.onClosed.\(suffix)")
    safari.safariViewControllerDidFinish(safari)
    #expect(messenger.sentMessageCount == 5)
    #expect(disposed == 1)
  }

  @Test func webAuthenticationManagerRejectsInvalidAndDuplicateSessionsAndTearsDownChannels() throws {
    let messenger = TestBinaryMessenger()
    let manager = WebAuthenticationSessionManager(messenger: messenger)
    let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.WebAuthenticationSession"
    let managerChannels: Set<String> = [
      "\(prefix)ManagerHostApi.create",
      "\(prefix)ManagerHostApi.isAvailable",
    ]
    #expect(messenger.registeredChannels == managerChannels)
    let invalid = WebAuthenticationSessionRequest(
      id: "auth-test",
      url: "about:blank",
      prefersEphemeralWebBrowserSession: true
    )
    #expect(throws: PigeonError.self) { try manager.create(request: invalid) }
    #expect(messenger.registeredChannels == managerChannels)

    let request = WebAuthenticationSessionRequest(
      id: "auth-test",
      url: "http://127.0.0.1/authenticate",
      prefersEphemeralWebBrowserSession: true,
      callbackUrlScheme: "pigeon-auth-fixture"
    )
    try manager.create(request: request)
    let suffix = "com.pichillilorenzo/flutter_webauthenticationsession_auth-test"
    let instanceChannels = ["canStart", "start", "cancel", "dispose"].map {
      "\(prefix)HostApi.\($0).\(suffix)"
    }
    #expect(messenger.registeredChannels == managerChannels.union(instanceChannels))
    #expect(throws: PigeonError.self) { try manager.create(request: request) }
    manager.dispose()
    #expect(messenger.registeredChannels.isEmpty)
    #expect(messenger.sentMessageCount == 0)
  }

  @Test func findInteractionRegistersItsCommandsPerWebViewAndUnregistersOnDisposal() {
    let messenger = TestBinaryMessenger()
    let webView = makeWebView()
    let id = "find-test"
    let controller = FindInteractionController(messenger: messenger, id: id, webView: webView, settings: nil)
    let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.FindInteractionHostApi"
    let suffix = "com.pichillilorenzo/flutter_inappwebview_find_interaction_\(id)"
    let commands = [
      "findAll", "findNext", "clearMatches", "setSearchText", "getSearchText",
      "isFindNavigatorVisible", "updateResultCount", "presentFindNavigator",
      "dismissFindNavigator", "getActiveFindSession",
    ]
    #expect(messenger.registeredChannels == Set(commands.map { "\(prefix).\($0).\(suffix)" }))
    controller.onFindResultReceived(searchId: "stale", activeMatchOrdinal: 1, numberOfMatches: 3, isDoneCounting: true)
    #expect(controller.activeFindSession == nil)
    #expect(messenger.sentMessageCount == 0)
    controller.dispose()
    #expect(messenger.registeredChannels.isEmpty)
  }

  @Test func webViewRegistersOnlyPigeonChannelsAndUnregistersThemOnDisposal() {
    let messenger = TestBinaryMessenger()
    let webView = makeWebView()
    let suffix = "final-webview-audit"
    let base = "dev.flutter.pigeon.flutter_inappwebview_ios."
    let delegate = WebViewChannelDelegate(webView: webView, channelName: suffix, binaryMessenger: messenger)

    #expect(messenger.registeredChannels.contains("\(base)WebViewNavigationHostApi.getUrl.\(suffix)"))
    let onlyPigeon = messenger.registeredChannels.allSatisfy { $0.hasPrefix(base) && $0.hasSuffix(".\(suffix)") }
    #expect(onlyPigeon)

    delegate.dispose()
    delegate.dispose()
    #expect(messenger.registeredChannels.isEmpty)
  }

  @Test func proxyOverrideUpdatesExistingAndNewDataStoresAndUnregistersCommands() {
    let messenger = TestBinaryMessenger()
    let defaultStore = WKWebsiteDataStore.nonPersistent()
    let existing = WKWebsiteDataStore.nonPersistent()
    let manager = ProxyManager(messenger: messenger, defaultStore: defaultStore)
    defer { manager.dispose() }

    let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.ProxyControllerHostApi"
    #expect(messenger.registeredChannels == ["\(prefix).setProxyOverride", "\(prefix).clearProxyOverride"])
    manager.attach(to: existing)
    manager.setProxyOverride(rules: [
      ProxyOverrideRule(url: "http://127.0.0.1:8080", allowFailover: false, matchDomains: ["proxy-fixture.invalid"]),
      ProxyOverrideRule(url: "http://127.0.0.1:70000"),
    ])

    let newStore = WKWebsiteDataStore.nonPersistent()
    manager.attach(to: newStore)
    for store in [defaultStore, existing, newStore] {
      #expect(store.proxyConfigurations.count == 1)
      #expect(store.proxyConfigurations.first?.matchDomains == ["proxy-fixture.invalid"])
      #expect(store.proxyConfigurations.first?.allowFailover == false)
    }

    manager.clearProxyOverride()
    for store in [defaultStore, existing, newStore] {
      #expect(store.proxyConfigurations.isEmpty)
    }
    manager.dispose()
    #expect(messenger.registeredChannels.isEmpty)
  }

  @Test func httpAuthDatabaseClearsIsolatedCredentialsAndUnregistersItsCommands() throws {
    let messenger = TestBinaryMessenger()
    let store = try #require(URLSessionConfiguration.ephemeral.urlCredentialStorage)
    try #require(store !== URLCredentialStorage.shared)
    let database = CredentialDatabase(messenger: messenger, store: store)
    defer { database.dispose() }

    let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.HttpAuthCredentialDatabaseHostApi"
    let commands = [
      "getAllAuthCredentials", "getHttpAuthCredentials", "setHttpAuthCredential",
      "removeHttpAuthCredential", "removeHttpAuthCredentials", "clearAllAuthCredentials",
    ]
    #expect(messenger.registeredChannels == Set(commands.map { "\(prefix).\($0)" }))

    let hosts = ["http-auth-first.invalid", "http-auth-second.invalid"]
    for host in hosts {
      let space = URLProtectionSpace(
        host: host, port: 443, protocol: "https", realm: nil,
        authenticationMethod: NSURLAuthenticationMethodHTTPBasic
      )
      store.set(URLCredential(user: "fixture", password: "fixture", persistence: .forSession), for: space)
    }
    #expect(Set(database.getAllAuthCredentials().map { $0.protectionSpace.host }) == Set(hosts))
    let scope = HttpAuthProtectionSpaceKey(host: hosts[0], port: 443, protocolName: "https", realm: "")
    #expect(database.getHttpAuthCredentials(space: scope).count == 1)
    database.clearAllAuthCredentials()
    #expect(database.getAllAuthCredentials().isEmpty)
    let remaining = store.allCredentials.values.flatMap(\.values)
    #expect(remaining.isEmpty)

    database.dispose()
    #expect(messenger.registeredChannels.isEmpty)
  }

  @Test func cookieManagerClearsAnIsolatedStoreAndUnregistersItsCommands() async throws {
    let messenger = TestBinaryMessenger()
    let dataStore = WKWebsiteDataStore.nonPersistent()
    let manager = MyCookieManager(messenger: messenger, dataStore: dataStore)
    defer { manager.dispose() }

    let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.CookieManagerHostApi"
    let commands = ["setCookie", "getCookies", "getAllCookies", "deleteCookie", "deleteCookies", "deleteAllCookies"]
    #expect(messenger.registeredChannels == Set(commands.map { "\(prefix).\($0)" }))

    let hosts = ["cookie-first.invalid", "cookie-second.invalid"]
    for host in hosts {
      let created = try await withCheckedThrowingContinuation { continuation in
        let request = CookieWriteRequest(url: "https://\(host)/", name: "fixture", value: "1", path: "/")
        manager.setCookie(request: request) { continuation.resume(with: $0) }
      }
      #expect(created)
    }
    #expect(Set(await dataStore.httpCookieStore.allCookies().map(\.domain)) == Set(hosts))

    let cleared = try await withCheckedThrowingContinuation { continuation in
      manager.deleteAllCookies { continuation.resume(with: $0) }
    }
    #expect(cleared)
    #expect(await dataStore.httpCookieStore.allCookies().isEmpty)

    manager.dispose()
    #expect(messenger.registeredChannels.isEmpty)
  }

  @Test func webStorageUsesMillisecondsForDateRemovalAndUnregistersItsCommands() async throws {
    let messenger = TestBinaryMessenger()
    let dataStore = WKWebsiteDataStore.nonPersistent()
    let manager = MyWebStorageManager(messenger: messenger, dataStore: dataStore)
    defer { manager.dispose() }

    let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.WebStorageManagerHostApi"
    let commands = ["fetchDataRecords", "removeDataFor", "removeDataModifiedSince"]
    #expect(messenger.registeredChannels == Set(commands.map { "\(prefix).\($0)" }))

    let cookie = try #require(HTTPCookie(properties: [
      .domain: "storage-date.invalid",
      .path: "/",
      .name: "pigeonStorageDate",
      .value: "fixture",
      .expires: Date().addingTimeInterval(86_400),
    ]))
    await dataStore.httpCookieStore.setCookie(cookie)
    #expect(await dataStore.httpCookieStore.allCookies().map(\.name) == [cookie.name])

    func removeCookies(since date: Date) async throws {
      try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
        manager.removeDataModifiedSince(
          dataTypes: [WKWebsiteDataTypeCookies],
          timestampMilliseconds: Int64(date.timeIntervalSince1970 * 1_000)
        ) { result in
          continuation.resume(with: result)
        }
      }
    }

    try await removeCookies(since: Date().addingTimeInterval(86_400))
    #expect(await dataStore.httpCookieStore.allCookies().map(\.name) == [cookie.name])
    try await removeCookies(since: Date().addingTimeInterval(-60))
    #expect(await dataStore.httpCookieStore.allCookies().isEmpty)

    manager.dispose()
    #expect(messenger.registeredChannels.isEmpty)
  }

  @Test func printJobDisposesOnlyItsOwnChannelsAndPreservesTheActiveJob() {
    let messenger = TestBinaryMessenger()
    let shared = UIPrintInteractionController.shared
    let first = PrintJobController(messenger: messenger, id: "print-first", job: shared)
    let second = PrintJobController(messenger: messenger, id: "print-second", job: shared)
    let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.PrintJobHostApi"
    let suffix = "com.pichillilorenzo/flutter_inappwebview_printjobcontroller_"
    let commands = ["dismiss", "getInfo", "dispose"]
    let firstChannels = Set(commands.map { "\(prefix).\($0).\(suffix)print-first" })
    let secondChannels = Set(commands.map { "\(prefix).\($0).\(suffix)print-second" })

    #expect(messenger.registeredChannels == firstChannels.union(secondChannels))
    first.dispose()
    #expect(messenger.registeredChannels == secondChannels)
    #expect(shared.delegate === second)
    second.disposeNoDismiss()
    #expect(messenger.registeredChannels.isEmpty)
    #expect(shared.delegate == nil)
  }

  @Test func pullToRefreshRegistersCommandsAndSendsItsEventPerWebView() {
    let messenger = TestBinaryMessenger()
    let id = "pull-test"
    let control = PullToRefreshControl(messenger: messenger, id: id, settings: nil)
    control.prepare()

    let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.PullToRefresh"
    let suffix = "com.pichillilorenzo/flutter_inappwebview_pull_to_refresh_\(id)"
    let commands = [
      "setEnabled", "isEnabled", "setRefreshing", "isRefreshing",
      "setColor", "setBackgroundColor", "setStyledTitle",
    ]
    #expect(messenger.registeredChannels == Set(commands.map { "\(prefix)HostApi.\($0).\(suffix)" }))
    control.sendActions(for: .valueChanged)
    #expect(control.shouldCallOnRefresh)
    #expect(messenger.sentMessageCount == 0)
    control.onRefresh()
    #expect(!control.shouldCallOnRefresh)
    #expect(messenger.sentMessageCount == 1)
    #expect(messenger.lastChannel == "\(prefix)FlutterApi.onRefresh.\(suffix)")
    control.dispose()
    #expect(messenger.registeredChannels.isEmpty)
  }

  @Test func navigationHostReturnsEmptyHistoryAndRejectsMissingState() throws {
    let webView = makeWebView()
    let host = WebViewNavigationHost(webView: webView)
    let history = try #require(host.getCopyBackForwardList())

    #expect(history.currentIndex == 0)
    #expect(history.items.isEmpty)
    #expect(!host.restoreState(state: nil))
    #expect(!host.restoreState(state: FlutterStandardTypedData(bytes: Data())))
  }

  @Test func disposingNavigationBridgeCancelsPendingPolicyOnce() async throws {
    let webView = makeWebView()
    webView.settings = InAppWebViewSettings().parse(settings: ["useShouldOverrideUrlLoading": true])
    let messenger = TestBinaryMessenger()
    let delegate = WebViewChannelDelegate(webView: webView, channelName: "navigation-test", binaryMessenger: messenger)
    webView.channelDelegate = delegate
    let recorder = NavigationPolicyRecorder(webView: webView)
    webView.navigationDelegate = recorder
    webView.loadHTMLString("<p>Pending navigation</p>", baseURL: URL(string: "https://portal.example"))

    for _ in 0..<100 where messenger.lastChannel == nil {
      try await Task.sleep(nanoseconds: 50_000_000)
    }
    #expect(messenger.lastChannel?.hasSuffix("shouldOverrideUrlLoading.navigation-test") == true)
    let lateReply = try #require(messenger.takeReply())
    #expect(recorder.policies.isEmpty)

    delegate.dispose()
    #expect(recorder.policies == [.cancel])
    lateReply(WebMessageApiPigeonCodec.shared.encode([WebViewNavigationPolicy.allow]))
    delegate.dispose()
    #expect(recorder.policies == [.cancel])
  }

  @Test func webContentProcessTerminationUsesTheWebViewsPigeonChannel() throws {
    let webView = makeWebView()
    let messenger = TestBinaryMessenger()
    let delegate = WebViewChannelDelegate(webView: webView, channelName: "process-test", binaryMessenger: messenger)
    webView.channelDelegate = delegate

    webView.webViewWebContentProcessDidTerminate(webView)

    #expect(messenger.lastChannel ==
      "dev.flutter.pigeon.flutter_inappwebview_ios.WebViewNavigationFlutterApi.onWebContentProcessDidTerminate.process-test")
    let reply = try #require(messenger.takeReply())
    reply(WebMessageApiPigeonCodec.shared.encode([nil] as [Any?]))

    delegate.dispose()
    webView.webViewWebContentProcessDidTerminate(webView)
    #expect(messenger.takeReply() == nil)
  }

  @Test func viewportEventsPreserveArgumentsAndStopAfterDisposal() throws {
    let webView = makeWebView()
    let messenger = TestBinaryMessenger()
    let suffix = "viewport-event-test"
    let delegate = WebViewChannelDelegate(webView: webView, channelName: suffix, binaryMessenger: messenger)
    let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.WebViewViewportFlutterApi"
    let codec = WebMessageApiPigeonCodec.shared
    let events: [(name: String, arguments: [Any?], send: () -> Void)] = [
      ("onScrollChanged", [Int64(-12), Int64(34)], { delegate.onScrollChanged(x: -12, y: 34) }),
      ("onOverScrolled", [Int64(34), Int64(-12), false, true], {
        delegate.onOverScrolled(x: 34, y: -12, clampedX: false, clampedY: true)
      }),
      ("onZoomScaleChanged", [1.25, 2.5], { delegate.onZoomScaleChanged(newScale: 2.5, oldScale: 1.25) }),
      ("onContentSizeChanged", [320.25, 640.5, 800.75, 1024.5], {
        delegate.onContentSizeChanged(
          oldContentSize: CGSize(width: 320.25, height: 640.5),
          newContentSize: CGSize(width: 800.75, height: 1024.5)
        )
      }),
    ]

    for event in events {
      event.send()
      #expect(messenger.lastChannel == "\(prefix).\(event.name).\(suffix)")
      #expect(messenger.lastMessage == codec.encode(event.arguments))
      let reply = try #require(messenger.takeReply())
      reply(codec.encode([nil] as [Any?]))
    }

    delegate.dispose()
    for event in events {
      event.send()
    }
    #expect(messenger.sentMessageCount == events.count)
  }

  @Test func interfaceEventsPreserveNativeMenuSelectionAndFullscreenTransitions() throws {
    let webView = makeWebView(settings: InAppWebViewSettings())
    let hostWindow = UIWindow(frame: UIScreen.main.bounds)
    hostWindow.addSubview(webView)
    webView.prepare()
    let initialMenuItems = UIMenuController.shared.menuItems
    defer {
      webView.dispose()
      webView.removeFromSuperview()
      UIMenuController.shared.menuItems = initialMenuItems
    }

    let messenger = TestBinaryMessenger()
    let suffix = "interface-events-test"
    let delegate = WebViewChannelDelegate(webView: webView, channelName: suffix, binaryMessenger: messenger)
    webView.channelDelegate = delegate
    let codec = WebMessageApiPigeonCodec.shared

    func expectEvent(_ event: String, arguments: [Any?]? = nil) throws {
      let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.WebViewUiFlutterApi."
      #expect(messenger.lastChannel == prefix + event + "." + suffix)
      #expect(messenger.lastMessage == arguments.flatMap { codec.encode($0) })
      let reply = try #require(messenger.takeReply())
      reply(codec.encode([] as [Any?]))
    }

    let url = "https://portal.example/item"
    delegate.onLongPressHitTestResult(hitTestResult: HitTestResult(type: .srcAnchorType, extra: url))
    try expectEvent("onLongPressHitTestResult", arguments: [WebViewHitTestResult(type: 7, extra: url)])

    let configuredItems: [[String: Any]] = [
      ["id": Int64.max, "title": "Numeric"],
      ["id": String(Int64.max), "title": "Textual"],
    ]
    webView.contextMenu = ["menuItems": configuredItems]
    _ = webView.hitTest(.zero, with: nil)
    SharedLastTouchPointTimestamp[webView] = Int64.max
    webView.onCreateContextMenu()
    try expectEvent("onCreateContextMenu", arguments: [WebViewHitTestResult(type: 0)])

    let items = try #require(UIMenuController.shared.menuItems)
    let numeric = try #require(items.first { $0.title == "Numeric" })
    let textual = try #require(items.first { $0.title == "Textual" })
    #expect(numeric.action != textual.action)
    _ = webView.perform(numeric.action)
    try expectEvent("onContextMenuActionItemClicked", arguments: [
      WebViewContextMenuIntegerId(value: Int64.max), "Numeric",
    ])
    _ = webView.perform(textual.action)
    try expectEvent("onContextMenuActionItemClicked", arguments: [
      WebViewContextMenuStringId(value: String(Int64.max)), "Textual",
    ])
    webView.onHideContextMenu()
    try expectEvent("onHideContextMenu")
    webView.onHideContextMenu()
    #expect(messenger.takeReply() == nil)

    let mediaWindow = UIWindow(frame: hostWindow.frame)
    let visible = Notification(name: UIWindow.didBecomeVisibleNotification, object: mediaWindow)
    webView.onEnterFullscreen(visible)
    try expectEvent("onEnterFullscreen")
    webView.onEnterFullscreen(visible)
    #expect(messenger.takeReply() == nil)
    let hidden = Notification(name: UIWindow.didBecomeHiddenNotification, object: mediaWindow)
    webView.onExitFullscreen(hidden)
    try expectEvent("onExitFullscreen")

    delegate.dispose()
    webView.onEnterFullscreen(visible)
    delegate.onContextMenuActionItemClicked(id: Int64.max, title: "After disposal")
    #expect(messenger.takeReply() == nil)
  }

  @Test func savedCredentialMatchesOnlyItsProtectionSpace() {
    let host = "\(UUID().uuidString.lowercased()).example"
    let portal = URLProtectionSpace(
      host: host, port: 443, protocol: "https", realm: "portal",
      authenticationMethod: NSURLAuthenticationMethodHTTPBasic
    )
    let otherPort = URLProtectionSpace(
      host: host, port: 8443, protocol: "https", realm: "portal",
      authenticationMethod: NSURLAuthenticationMethodHTTPBasic
    )
    let otherRealm = URLProtectionSpace(
      host: host, port: 443, protocol: "https", realm: "outro",
      authenticationMethod: NSURLAuthenticationMethodHTTPBasic
    )
    let credential = URLCredential(user: "test", password: "test", persistence: .forSession)
    CredentialDatabase.credentialStore.setDefaultCredential(credential, for: portal)
    defer { CredentialDatabase.credentialStore.remove(credential, for: portal) }

    #expect(CredentialDatabase.savedCredential(for: portal)?.user == credential.user)
    #expect(CredentialDatabase.savedCredential(for: otherPort) == nil)
    #expect(CredentialDatabase.savedCredential(for: otherRealm) == nil)
  }

  @Test func postWebMessagePreservesTextAndBinaryData() async throws {
    let webView = makeWebView()
    let origin = "https://portal.example"
    webView.loadHTMLString("""
      <script>
        window.receivedMessages = [];
        window.addEventListener('message', (event) => {
          window.receivedMessages.push(event.data instanceof ArrayBuffer
            ? Array.from(new Uint8Array(event.data)) : event.data);
        });
      </script>
      """, baseURL: URL(string: origin))
    try await waitForScript("window.location.origin === 'https://portal.example' && Array.isArray(window.receivedMessages)", in: webView)

    let text = "Aspas \"e'\", barra \\, nova linha\n e separadores \u{2028}\u{2029}"
    try webView.postWebMessage(message: WebMessage(data: text, type: .string, ports: nil), targetOrigin: origin)

    let bytes = Data([0, 42, 255])
    let data = FlutterStandardTypedData(bytes: bytes)
    try webView.postWebMessage(message: WebMessage(data: data, type: .arrayBuffer, ports: nil), targetOrigin: nil)
    try await waitForScript("window.receivedMessages.length === 2", in: webView)

    let receivedText = try await webView.evaluateJavaScript("window.receivedMessages[0]") as? String
    let receivedBytes = try await webView.evaluateJavaScript("window.receivedMessages[1]") as? [NSNumber]
    #expect(receivedText == text)
    #expect(receivedBytes?.map(\.uint8Value) == Array(bytes))
  }

  @Test func postWebMessageRejectsInvalidExplicitOrigins() {
    let webView = makeWebView()
    let message = WebMessage(data: "test", type: .string, ports: nil)
    for origin in ["", "relative/path", "https://", "https://portal.example:65536"] {
      #expect(throws: (any Error).self) {
        try webView.postWebMessage(message: message, targetOrigin: origin)
      }
    }
  }

  @Test func customSchemeCompletesOnceAndReportsUnknownFrame() throws {
    let webView = makeWebView()
    let messenger = TestBinaryMessenger()
    let suffix = "custom-scheme-test"
    webView.channelDelegate = WebViewChannelDelegate(webView: webView, channelName: suffix, binaryMessenger: messenger)
    defer { webView.channelDelegate?.dispose() }
    let codec = WebMessageApiPigeonCodec.shared
    let handler = CustomSchemeHandler()
    let success = SchemeTestTask()
    handler.webView(webView, start: success)
    #expect(messenger.lastChannel ==
      "dev.flutter.pigeon.flutter_inappwebview_ios.WebViewUiFlutterApi.onLoadResourceWithCustomScheme.\(suffix)")
    let message = try #require(messenger.lastMessage)
    let arguments = try #require(codec.decode(message) as? [Any?])
    let request = try #require(arguments.first as? WebViewResourceRequest)
    #expect(request.url == success.request.url?.absoluteString)
    #expect(request.method == "GET")
    #expect(request.isForMainFrame == nil)

    let bytes = Data([10, 20])
    let envelope = codec.encode([WebViewCustomSchemeResponse(
      data: FlutterStandardTypedData(bytes: bytes),
      contentType: "application/octet-stream",
      contentEncoding: "utf-8"
    )])
    let reply = try #require(messenger.takeReply())
    reply(envelope)
    reply(envelope)
    #expect(success.events == ["response", "data", "finish"])
    #expect(success.data == bytes)

    let missing = SchemeTestTask()
    handler.webView(webView, start: missing)
    messenger.takeReply()?(codec.encode([nil] as [Any?]))
    #expect(missing.events == ["failure"])

    let failed = SchemeTestTask()
    handler.webView(webView, start: failed)
    messenger.takeReply()?(codec.encode(["error", nil, nil] as [Any?]))
    #expect(failed.events == ["failure"])

    let unhandled = SchemeTestTask()
    handler.webView(webView, start: unhandled)
    messenger.takeReply()?(nil)
    #expect(unhandled.events == ["failure"])

    let stopped = SchemeTestTask()
    handler.webView(webView, start: stopped)
    handler.webView(webView, stop: stopped)
    messenger.takeReply()?(envelope)
    #expect(stopped.events.isEmpty)

    let pending = SchemeTestTask()
    handler.webView(webView, start: pending)
    let lateReply = try #require(messenger.takeReply())
    webView.channelDelegate?.dispose()
    lateReply(envelope)
    #expect(pending.events == ["failure"])

    let disconnected = SchemeTestTask()
    handler.webView(webView, start: disconnected)
    #expect(disconnected.events == ["failure"])
    #expect(messenger.takeReply() == nil)
  }

  @Test func promptRepliesOnlyOnceAndDisposalCancelsPendingReplies() throws {
    let webView = makeWebView()
    let messenger = TestBinaryMessenger()
    let delegate = WebViewChannelDelegate(webView: webView, channelName: "prompt-test", binaryMessenger: messenger)
    let codec = WebMessageApiPigeonCodec.shared
    var values: [String?] = []
    let prompt = WebViewChannelDelegate.JsPromptCallback()
    prompt.nonNullSuccess = { response in
      values.append(response.value)
      return false
    }
    let url = URL(string: "https://portal.example/frame")!
    delegate.onJsPrompt(url: url, message: "Message", defaultValue: "Initial", isMainFrame: false, callback: prompt)
    let message = try #require(messenger.lastMessage)
    let arguments = try #require(codec.decode(message) as? [Any?])
    let request = try #require(arguments.first as? WebViewJavaScriptDialogRequest)
    #expect(request.url == url.absoluteString)
    #expect(request.message == "Message")
    #expect(request.defaultValue == "Initial")
    #expect(!request.isMainFrame)

    let reply = try #require(messenger.takeReply())
    let envelope = codec.encode([WebViewJavaScriptDialogResponse(
      message: "Replaced message", confirmButtonTitle: "OK", handledByClient: true, value: "Answer", action: 0
    )])
    reply(envelope)
    reply(envelope)
    #expect(values == ["Answer"])

    var cancellations = 0
    let pending = WebViewChannelDelegate.JsPromptCallback()
    pending.nonNullSuccess = prompt.nonNullSuccess
    pending.error = { _, _, _ in cancellations += 1 }
    delegate.onJsPrompt(url: nil, message: "Pending", defaultValue: nil, isMainFrame: true, callback: pending)
    let lateReply = try #require(messenger.takeReply())
    delegate.dispose()
    lateReply(envelope)
    #expect(cancellations == 1)
    #expect(values == ["Answer"])
  }

  @Test func securityPermissionPreservesFrameAndDeniesMissingDecision() async throws {
    let webView = makeWebView()
    let messenger = TestBinaryMessenger()
    webView.channelDelegate = WebViewChannelDelegate(webView: webView, channelName: "security-test", binaryMessenger: messenger)
    defer { webView.channelDelegate?.dispose() }

    let receiver = SecurityFrameRecorder()
    let messages = webView.configuration.userContentController
    messages.add(receiver, name: "securityFrame")
    defer { messages.removeScriptMessageHandler(forName: "securityFrame") }
    webView.loadHTMLString(
      "<script>window.webkit.messageHandlers.securityFrame.postMessage(null);</script>",
      baseURL: URL(string: "https://portal.example")
    )
    for _ in 0..<100 where receiver.frame == nil {
      try await Task.sleep(nanoseconds: 20_000_000)
    }
    let frame = try #require(receiver.frame)
    var decisions: [WKPermissionDecision] = []
    webView.webView(
      webView, requestMediaCapturePermissionFor: frame.securityOrigin, initiatedByFrame: frame,
      type: .cameraAndMicrophone
    ) { decisions.append($0) }

    let reply = try await securityReply(messenger, event: "onPermissionRequest")
    let codec = WebMessageApiPigeonCodec.shared
    let request = try securityRequest(messenger, as: WebViewPermissionRequest.self)
    #expect(request.origin == "https://portal.example")
    #expect(request.frame.isMainFrame)
    #expect(request.frame.securityOrigin.host == "portal.example")
    #expect(request.resources == [.cameraAndMicrophone])
    reply(codec.encode([nil] as [Any?]))
    reply(codec.encode([Int64(1)]))
    #expect(decisions == [.deny])
  }

  @Test func securityRepliesCancelClientCertificateAndKeepLegacyTLSDisabled() async throws {
    let webView = makeWebView()
    let messenger = TestBinaryMessenger()
    webView.channelDelegate = WebViewChannelDelegate(webView: webView, channelName: "security-test", binaryMessenger: messenger)
    defer { webView.channelDelegate?.dispose() }

    let challenge = makeSecurityChallenge(method: NSURLAuthenticationMethodClientCertificate)
    var outcomes: [URLSession.AuthChallengeDisposition] = []
    webView.webView(webView, didReceive: challenge) { disposition, credential in
      outcomes.append(disposition)
      #expect(credential == nil)
    }
    let clientReply = try await securityReply(messenger, event: "onReceivedClientCertRequest")
    let codec = WebMessageApiPigeonCodec.shared
    let space = try securityRequest(messenger, as: WebViewProtectionSpace.self)
    #expect(space.host == "portal.example")
    #expect(space.port == 443)
    #expect(space.protocolName == "https")
    #expect(space.authenticationMethod == NSURLAuthenticationMethodClientCertificate)
    clientReply(codec.encode([WebViewClientCertResponse(certificatePath: "", action: 0)]))
    #expect(outcomes == [.cancelAuthenticationChallenge])

    var allowsLegacyTLS: [Bool] = []
    let tlsChallenge = makeSecurityChallenge(method: NSURLAuthenticationMethodServerTrust)
    webView.webView(webView, authenticationChallenge: tlsChallenge, shouldAllowDeprecatedTLS: {
      allowsLegacyTLS.append($0)
    })
    let tlsReply = try await securityReply(messenger, event: "shouldAllowDeprecatedTLS")
    let tlsRequest = try securityRequest(messenger, as: WebViewAuthenticationChallenge.self)
    #expect(tlsRequest.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust)
    tlsReply(codec.encode([nil] as [Any?]))
    tlsReply(codec.encode([true]))
    #expect(allowsLegacyTLS == [false])
  }

  @Test func securityDisposalResolvesInFlightAuthenticationOnce() async throws {
    let webView = makeWebView()
    let messenger = TestBinaryMessenger()
    let delegate = WebViewChannelDelegate(webView: webView, channelName: "security-test", binaryMessenger: messenger)
    webView.channelDelegate = delegate
    let challenge = makeSecurityChallenge(method: NSURLAuthenticationMethodHTTPBasic)
    var outcomes: [URLSession.AuthChallengeDisposition] = []
    let record: (URLSession.AuthChallengeDisposition, URLCredential?) -> Void = { disposition, credential in
      outcomes.append(disposition)
      #expect(credential == nil)
    }

    webView.webView(webView, didReceive: challenge, completionHandler: record)
    let reply = try await securityReply(messenger, event: "onReceivedHttpAuthRequest")
    webView.webView(webView, didReceive: challenge, completionHandler: record)
    delegate.dispose()
    let expected: [URLSession.AuthChallengeDisposition] = [.performDefaultHandling, .performDefaultHandling]
    #expect(outcomes == expected)
    reply(WebMessageApiPigeonCodec.shared.encode([WebViewHttpAuthResponse(
      username: "unused", password: "unused", permanentPersistence: false, action: 1
    )]))
    #expect(outcomes == expected)
  }

  @Test func securityCaptureEventsPreserveNullableRawStates() throws {
    let webView = makeWebView()
    let messenger = TestBinaryMessenger()
    let delegate = WebViewChannelDelegate(webView: webView, channelName: "security-test", binaryMessenger: messenger)
    defer { delegate.dispose() }
    let codec = WebMessageApiPigeonCodec.shared
    let prefix = "dev.flutter.pigeon.flutter_inappwebview_ios.WebViewSecurityFlutterApi."

    delegate.onCameraCaptureStateChanged(oldState: nil, newState: .active)
    #expect(messenger.lastChannel == prefix + "onCameraCaptureStateChanged.security-test")
    #expect(messenger.lastMessage == codec.encode([nil, Int64(WKMediaCaptureState.active.rawValue)] as [Any?]))
    let cameraReply = try #require(messenger.takeReply())
    cameraReply(codec.encode([] as [Any?]))

    delegate.onMicrophoneCaptureStateChanged(oldState: .muted, newState: nil)
    #expect(messenger.lastChannel == prefix + "onMicrophoneCaptureStateChanged.security-test")
    #expect(messenger.lastMessage == codec.encode([Int64(WKMediaCaptureState.muted.rawValue), nil] as [Any?]))
    let microphoneReply = try #require(messenger.takeReply())
    microphoneReply(codec.encode([] as [Any?]))
  }

  private func securityReply(_ messenger: TestBinaryMessenger, event: String) async throws -> FlutterBinaryReply {
    let channel = "dev.flutter.pigeon.flutter_inappwebview_ios.WebViewSecurityFlutterApi.\(event).security-test"
    for _ in 0..<100 where messenger.lastChannel != channel {
      try await Task.sleep(nanoseconds: 20_000_000)
    }
    #expect(messenger.lastChannel == channel)
    return try #require(messenger.takeReply())
  }

  private func securityRequest<T>(_ messenger: TestBinaryMessenger, as _: T.Type) throws -> T {
    let message = try #require(messenger.lastMessage)
    let payload = try #require(WebMessageApiPigeonCodec.shared.decode(message) as? [Any?])
    return try #require(payload.first as? T)
  }

  private func makeSecurityChallenge(method: String) -> URLAuthenticationChallenge {
    let space = URLProtectionSpace(
      host: "portal.example", port: 443, protocol: "https", realm: nil, authenticationMethod: method
    )
    return URLAuthenticationChallenge(
      protectionSpace: space, proposedCredential: nil, previousFailureCount: 0,
      failureResponse: nil, error: nil, sender: SecurityChallengeSender()
    )
  }

  @Test func incognitoCanOnlyBeChangedAtCreation() throws {
    let regular = makeWebView(settings: InAppWebViewSettings())
    #expect(regular.configuration.websiteDataStore.isPersistent)
    #expect(throws: (any Error).self) {
      try regular.setSettings(settingsMap: ["incognito": true, "isUserInteractionEnabled": false])
    }
    #expect(regular.isUserInteractionEnabled)
    #expect(regular.getSettings()?["incognito"] as? Bool == false)

    let privateSettings = InAppWebViewSettings().parse(settings: ["incognito": true])
    let incognito = makeWebView(settings: privateSettings)
    #expect(incognito.getSettings()?["incognito"] as? Bool == true)
    #expect(throws: (any Error).self) {
      try incognito.setSettings(settingsMap: ["incognito": false])
    }
    try incognito.setSettings(settingsMap: ["isUserInteractionEnabled": false, "incognito": NSNull()])
    #expect(!incognito.isUserInteractionEnabled)
    #expect(!incognito.configuration.websiteDataStore.isPersistent)
  }

  private func waitForScript(_ source: String, in webView: InAppWebView) async throws {
    for _ in 0..<100 {
      if (try? await webView.evaluateJavaScript(source) as? Bool) == true {
        return
      }
      try await Task.sleep(nanoseconds: 50_000_000)
    }
    throw URLError(.timedOut)
  }

  private func makeWebView(settings: InAppWebViewSettings? = nil) -> InAppWebView {
    let configuration = InAppWebView.preWKWebViewConfiguration(settings: settings)
    let webView = InAppWebView(id: nil, plugin: nil, frame: .zero, configuration: configuration, contextMenu: nil)
    webView.settings = settings
    return webView
  }
}

private final class SchemeTestTask: NSObject, WKURLSchemeTask {
  let request = URLRequest(url: URL(string: "custom-test://local/resource")!)
  private(set) var events: [String] = []
  private(set) var data = Data()

  func didReceive(_ response: URLResponse) { events.append("response") }
  func didReceive(_ data: Data) {
    events.append("data")
    self.data.append(data)
  }
  func didFinish() { events.append("finish") }
  func didFailWithError(_ error: any Error) { events.append("failure") }
}

@MainActor
private final class SecurityFrameRecorder: NSObject, WKScriptMessageHandler {
  private(set) var frame: WKFrameInfo?

  func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
    frame = message.frameInfo
  }
}

private final class SecurityChallengeSender: NSObject, URLAuthenticationChallengeSender {
  func use(_ credential: URLCredential, for challenge: URLAuthenticationChallenge) {}
  func continueWithoutCredential(for challenge: URLAuthenticationChallenge) {}
  func cancel(_ challenge: URLAuthenticationChallenge) {}
}

@MainActor
private final class NavigationPolicyRecorder: NSObject, WKNavigationDelegate {
  let webView: InAppWebView
  private(set) var policies: [WKNavigationActionPolicy] = []

  init(webView: InAppWebView) {
    self.webView = webView
  }

  func webView(
    _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
    decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
  ) {
    self.webView.webView(webView, decidePolicyFor: action) { policy in
      self.policies.append(policy)
      decisionHandler(policy)
    }
  }
}

private final class TestBinaryMessenger: NSObject, FlutterBinaryMessenger {
  private(set) var lastChannel: String?
  private(set) var lastMessage: Data?
  private(set) var sentMessageCount = 0
  private(set) var registeredChannels = Set<String>()
  private var reply: FlutterBinaryReply?

  func send(onChannel channel: String, message: Data?) {
    send(onChannel: channel, message: message, binaryReply: nil)
  }
  func send(onChannel channel: String, message: Data?, binaryReply callback: FlutterBinaryReply?) {
    sentMessageCount += 1
    lastChannel = channel
    lastMessage = message
    reply = callback
  }

  func takeReply() -> FlutterBinaryReply? {
    defer { reply = nil }
    return reply
  }

  func setMessageHandlerOnChannel(_ channel: String, binaryMessageHandler handler: FlutterBinaryMessageHandler?)
    -> FlutterBinaryMessengerConnection {
    if handler != nil {
      registeredChannels.insert(channel)
    } else {
      registeredChannels.remove(channel)
    }
    return 0
  }
  func cleanUpConnection(_ connection: FlutterBinaryMessengerConnection) {}
}
