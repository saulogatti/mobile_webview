//
//  SafariViewController.swift
//  flutter_inappwebview
//
//  Created by Lorenzo on 25/09/18.
//

import Foundation
import SafariServices
import Flutter

public class SafariViewController: SFSafariViewController, SFSafariViewControllerDelegate, Disposable {
    static let METHOD_CHANNEL_NAME_PREFIX = "com.pichillilorenzo/flutter_chromesafaribrowser_"
    private var channelDelegate: SafariViewControllerChannelDelegate?
    let safariSettings: SafariBrowserSettings
    private let menuItems: [SafariBrowserMenuItem]
    private var onDispose: (() -> Void)?
    private var opened = false
    private var closing = false
    private var closeCompletions: [() -> Void] = []

    init(
        messenger: FlutterBinaryMessenger,
        id: String,
        url: URL,
        menuItems: [SafariBrowserMenuItem],
        safariSettings: SafariBrowserSettings,
        onDispose: @escaping () -> Void
    ) {
        self.menuItems = menuItems
        self.safariSettings = safariSettings
        self.onDispose = onDispose
        let configuration = SFSafariViewController.Configuration()
        Self.prepareConfig(configuration: configuration, safariSettings: safariSettings)
        super.init(url: url, configuration: configuration)
        channelDelegate = SafariViewControllerChannelDelegate(
            safariViewController: self,
            messenger: messenger,
            suffix: Self.METHOD_CHANNEL_NAME_PREFIX + id
        )
        delegate = self
    }

    public static func prepareConfig(configuration: SFSafariViewController.Configuration, safariSettings: SafariBrowserSettings) {
        configuration.entersReaderIfAvailable = safariSettings.entersReaderIfAvailable
        configuration.barCollapsingEnabled = safariSettings.barCollapsingEnabled
        if let activityButtonMap = safariSettings.activityButton {
            configuration.activityButton = .fromMap(map: activityButtonMap)
        }
        if let eventAttributionMap = safariSettings.eventAttribution {
            configuration.eventAttribution = .fromMap(map: eventAttributionMap)
        }
    }
    
    func prepareSafariBrowser() {
        self.dismissButtonStyle = SFSafariViewController.DismissButtonStyle(rawValue: safariSettings.dismissButtonStyle)!
        
        if let preferredBarTintColor = safariSettings.preferredBarTintColor, !preferredBarTintColor.isEmpty {
            self.preferredBarTintColor = UIColor(hexString: preferredBarTintColor)
        }
        if let preferredControlTintColor = safariSettings.preferredControlTintColor, !preferredControlTintColor.isEmpty {
            self.preferredControlTintColor = UIColor(hexString: preferredControlTintColor)
        }
        
        self.modalPresentationStyle = UIModalPresentationStyle(rawValue: safariSettings.presentationStyle)!
        self.modalTransitionStyle = UIModalTransitionStyle(rawValue: safariSettings.transitionStyle)!
    }
    
    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        guard !opened else { return }
        opened = true
        channelDelegate?.onOpened()
    }

    public override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if !closing && (isBeingDismissed || presentingViewController == nil) {
            tearDown(notifyClosed: true)
        }
    }

    func close(completion: (() -> Void)? = nil) {
        guard channelDelegate != nil else {
            completion?()
            return
        }
        if let completion = completion { closeCompletions.append(completion) }
        guard !closing else { return }
        closing = true

        if isBeingDismissed, let transition = transitionCoordinator,
           transition.animate(alongsideTransition: nil, completion: { context in
               if context.isCancelled {
                   self.dismissBrowser()
               } else {
                   self.tearDown(notifyClosed: true)
               }
           }) {
            return
        }
        dismissBrowser()
    }

    private func dismissBrowser() {
        guard presentingViewController != nil else {
            tearDown(notifyClosed: true)
            return
        }
        dismiss(animated: true) {
            self.tearDown(notifyClosed: true)
        }
    }

    public func safariViewControllerDidFinish(_ controller: SFSafariViewController) {
        close()
    }

    public func safariViewController(_ controller: SFSafariViewController,
                              didCompleteInitialLoad didLoadSuccessfully: Bool) {
        channelDelegate?.onCompletedInitialLoad(didLoadSuccessfully: didLoadSuccessfully)
    }
    
    public func safariViewController(_ controller: SFSafariViewController, activityItemsFor url: URL, title: String?) -> [UIActivity] {
        menuItems.map { item in
            CustomUIActivity(label: item.label, image: .fromMap(map: item.image)) { [weak self] in
                self?.channelDelegate?.onItemActionPerform(id: item.id, url: url, title: title)
            }
        }
    }

    public func safariViewController(_ controller: SFSafariViewController, initialLoadDidRedirectTo url: URL) {
        channelDelegate?.onInitialLoadDidRedirect(url: url)
    }
    
    public func safariViewControllerWillOpenInBrowser(_ controller: SFSafariViewController) {
        channelDelegate?.onWillOpenInBrowser()
    }
    
    public func dispose() {
        tearDown(notifyClosed: false)
    }

    private func tearDown(notifyClosed: Bool) {
        let channel = channelDelegate
        channelDelegate = nil
        channel?.unregister()
        delegate = nil
        let removeBrowser = onDispose
        onDispose = nil
        removeBrowser?()

        if notifyClosed { channel?.onClosed() }
        let completions = closeCompletions
        closeCompletions.removeAll()
        completions.forEach { $0() }
    }

    deinit {
        debugPrint("SafariViewController - dealloc")
        dispose()
    }
}
