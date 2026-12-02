//
//  FindInteractionController.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 07/10/22.
//

import Foundation
import Flutter
import UIKit

public class FindInteractionController: NSObject, Disposable {
    static let METHOD_CHANNEL_NAME_PREFIX = "com.pichillilorenzo/flutter_inappwebview_find_interaction_"

    var webView: InAppWebView?
    private var channelDelegate: FindInteractionChannelDelegate?
    private var searchId: String?

    private var settings: FindInteractionSettings?
    
    private var _searchText: String? = nil
    var searchText: String? {
        get {
            if let webView = webView, webView.isFindInteractionEnabled, let interaction = webView.findInteraction {
                return  interaction.searchText
            }
            return _searchText
        }
        set {
            if let webView = webView, webView.isFindInteractionEnabled, let interaction = webView.findInteraction {
                interaction.searchText = newValue
            }
            self._searchText = newValue
        }
    }
    
    private var _activeFindSession: FindSession? = nil
    var activeFindSession: FindSession? {
        get {
            if let webView = webView, webView.isFindInteractionEnabled, let interaction = webView.findInteraction {
                if let activeFindSession = interaction.activeFindSession {
                    return FindSession.fromUIFindSession(uiFindSession: activeFindSession)
                }
                return nil
            }
            return _activeFindSession
        }
        set {
            self._activeFindSession = newValue
        }
    }
    
    public convenience init(plugin: InAppWebViewFlutterPlugin, id: Any, webView: InAppWebView, settings: FindInteractionSettings?) {
        self.init(messenger: plugin.registrar.messenger(), id: id, webView: webView, settings: settings)
    }

    init(messenger: FlutterBinaryMessenger, id: Any, webView: InAppWebView, settings: FindInteractionSettings?) {
        super.init()
        self.webView = webView
        self.settings = settings
        channelDelegate = FindInteractionChannelDelegate(
            controller: self,
            messenger: messenger,
            suffix: Self.METHOD_CHANNEL_NAME_PREFIX + String(describing: id)
        )
    }

    public func prepare() {
//        if let settings = settings {
//
//        }
    }
    
    public func findAll(find: String?, completionHandler: ((Any?, Error?) -> Void)?) {
        guard let webView = webView, let query = find ?? searchText else {
            completionHandler?(nil, nil)
            return
        }
        if find != nil { searchText = query }

        if webView.isFindInteractionEnabled {
            searchId = nil
            activeFindSession = nil
            presentFindNavigator()
            completionHandler?(nil, nil)
        } else if query.isEmpty {
            clearMatches(completionHandler: completionHandler)
        } else {
            do {
                let literal = String(decoding: try JSONEncoder().encode(query), as: UTF8.self)
                let id = UUID().uuidString
                searchId = id
                activeFindSession = nil
                let script = "window.\(JavaScriptBridgeJS.get_JAVASCRIPT_BRIDGE_NAME())._findAllAsync(\(literal), '\(id)');"
                webView.evaluateJavaScript(script, completionHandler: completionHandler)
            } catch {
                completionHandler?(nil, error)
            }
        }
    }

    func presentFindNavigator() {
        guard let webView = webView, let interaction = webView.findInteraction,
              !interaction.isFindNavigatorVisible else { return }
        if !webView.isFirstResponder {
            _ = webView.becomeFirstResponder()
        }
        interaction.presentFindNavigator(showingReplace: false)
    }

    func onFindResultReceived(searchId: String, activeMatchOrdinal: Int, numberOfMatches: Int, isDoneCounting: Bool) {
        guard searchId == self.searchId else { return }
        if isDoneCounting {
            activeFindSession = FindSession(
                resultCount: numberOfMatches,
                highlightedResultIndex: activeMatchOrdinal,
                searchResultDisplayStyle: UIFindSession.SearchResultDisplayStyle.none.rawValue
            )
        }
        channelDelegate?.onFindResultReceived(
            activeMatchOrdinal: activeMatchOrdinal,
            numberOfMatches: numberOfMatches,
            isDoneCounting: isDoneCounting
        )
    }

    public func findNext(forward: Bool, completionHandler: ((Any?, Error?) -> Void)?) {
        guard let webView else {
            if let completionHandler = completionHandler {
                completionHandler(nil, nil)
            }
            return
        }
        if webView.isFindInteractionEnabled {
            if let interaction = webView.findInteraction {
                if forward {
                    interaction.findNext()
                } else {
                    interaction.findPrevious()
                }
            }
            if let completionHandler = completionHandler {
                completionHandler(nil, nil)
            }
        } else {
            webView.evaluateJavaScript("window.\(JavaScriptBridgeJS.get_JAVASCRIPT_BRIDGE_NAME())._findNext(\(forward ? "true" : "false"));", completionHandler: completionHandler)
        }
    }

    public func clearMatches(completionHandler: ((Any?, Error?) -> Void)?) {
        searchId = nil
        activeFindSession = nil
        guard let webView else {
            if let completionHandler = completionHandler {
                completionHandler(nil, nil)
            }
            return
        }
        if webView.isFindInteractionEnabled {
            if let interaction = webView.findInteraction {
                searchText = nil
                interaction.dismissFindNavigator()
            }
            if let completionHandler = completionHandler {
                completionHandler(nil, nil)
            }
        } else {
            webView.evaluateJavaScript("window.\(JavaScriptBridgeJS.get_JAVASCRIPT_BRIDGE_NAME())._clearMatches();", completionHandler: completionHandler)
        }
    }
    
    public func dispose() {
        channelDelegate?.dispose()
        channelDelegate = nil
        webView = nil
        activeFindSession = nil
        searchId = nil
    }
    
    deinit {
        debugPrint("FindInteractionControl - dealloc")
        dispose()
    }
}
