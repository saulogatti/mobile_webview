import Foundation
import WebKit

private let javaScriptDisabledMessage = "JavaScript evaluation is disabled when Apple Pay is enabled"

final class JavaScriptExecutionHost: JavaScriptExecutionHostApi {
    private weak var webView: InAppWebView?

    init(webView: InAppWebView) {
        self.webView = webView
    }

    func evaluateJavascript(
        source: String, contentWorldName: String?,
        completion: @escaping (Result<JavaScriptExecutionResult?, Error>) -> Void
    ) {
        execute(contentWorldName: contentWorldName, completion: completion) { webView, world, reply in
            webView.executeJavaScript(source: source, contentWorld: world, completion: reply)
        }
    }

    func callAsyncJavaScript(
        functionBody: String, arguments: [String: Any?], contentWorldName: String?,
        completion: @escaping (Result<JavaScriptExecutionResult?, Error>) -> Void
    ) {
        execute(contentWorldName: contentWorldName, completion: completion) { webView, world, reply in
            // An explicitly null argument must still be present in WebKit's argument dictionary.
            let nativeArguments = arguments.mapValues { $0 ?? NSNull() }
            webView.executeAsyncJavaScript(
                functionBody: functionBody, arguments: nativeArguments,
                contentWorld: world ?? .page, completion: reply
            )
        }
    }

    func injectJavascriptFileFromUrl(
        url: String, attributes: JavaScriptFileAttributes?, callbackId: String?,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        guard let webView = webView else {
            completion(.failure(unavailableWebView()))
            return
        }
        guard !url.isEmpty else {
            completion(.failure(PigeonError(code: "invalid_script_url", message: "The script URL is empty.", details: nil)))
            return
        }
        guard webView.settings?.applePayAPIEnabled != true else {
            completion(.failure(PigeonError(code: "javascript_execution_disabled", message: javaScriptDisabledMessage, details: nil)))
            return
        }
        webView.injectJavaScriptFile(url: url, attributes: attributes, callbackId: callbackId) { result in
            switch result {
            case .success:
                completion(.success(()))
            case .failure(let error):
                completion(.failure(PigeonError(
                    code: "javascript_file_injection_failed", message: Util.javaScriptErrorMessage(error), details: nil
                )))
            }
        }
    }

    func addUserScript(script: JavaScriptUserScript) throws {
        let webView = try userScriptWebView()
        let controller = webView.configuration.userContentController
        controller.addUserOnlyScript(UserScript(
            groupName: script.groupName,
            source: script.source,
            injectionTime: script.injectionTime.webKitValue,
            forMainFrameOnly: script.forMainFrameOnly,
            in: WKContentWorld.forPlugin(name: script.contentWorldName, windowId: webView.windowId),
            allowedOriginRules: script.allowedOriginRules
        ))
        controller.sync(scriptMessageHandler: webView)
    }

    func removeUserScript(injectionTime: JavaScriptUserScriptTime, index: Int64) throws {
        let controller = try userScriptWebView().configuration.userContentController
        let time = injectionTime.webKitValue
        guard let index = Int(exactly: index), controller.userOnlyScripts[time]?.indices.contains(index) == true else {
            throw PigeonError(code: "invalid_user_script_index", message: "The user script is absent at this index.", details: nil)
        }
        controller.removeUserOnlyScript(at: index, injectionTime: time)
    }

    func removeUserScriptsByGroupName(groupName: String) throws {
        try userScriptWebView().configuration.userContentController.removeUserOnlyScripts(with: groupName)
    }

    func removeAllUserScripts() throws {
        try userScriptWebView().configuration.userContentController.removeAllUserOnlyScripts()
    }

    private func userScriptWebView() throws -> InAppWebView {
        guard let webView = webView else { throw unavailableWebView() }
        guard webView.windowId == nil else {
            throw PigeonError(code: "user_scripts_in_shared_window", message: "User scripts are shared with the opener WebView.", details: nil)
        }
        return webView
    }

    private func execute(
        contentWorldName: String?,
        completion: @escaping (Result<JavaScriptExecutionResult?, Error>) -> Void,
        operation: (InAppWebView, WKContentWorld?, @escaping (Result<Any?, Error>) -> Void) -> Void
    ) {
        guard let webView = webView else {
            completion(.success(nil))
            return
        }
        guard webView.settings?.applePayAPIEnabled != true else {
            completion(.success(JavaScriptExecutionResult(error: javaScriptDisabledMessage)))
            return
        }
        let world = contentWorldName.map { WKContentWorld.forPlugin(name: $0, windowId: webView.windowId) }
        operation(webView, world) { result in
            switch result {
            case .success(let value):
                if let value = value, !isJavaScriptResultEncodable(value) {
                    completion(.success(JavaScriptExecutionResult(error: "The JavaScript result cannot be encoded.")))
                } else {
                    completion(.success(JavaScriptExecutionResult(value: value)))
                }
            case .failure(let error):
                completion(.success(JavaScriptExecutionResult(error: Util.javaScriptErrorMessage(error))))
            }
        }
    }
}

private func unavailableWebView() -> PigeonError {
    PigeonError(code: "web_view_unavailable", message: "The WebView is unavailable.", details: nil)
}

private extension JavaScriptUserScriptTime {
    var webKitValue: WKUserScriptInjectionTime {
        switch self {
        case .documentStart: return .atDocumentStart
        case .documentEnd: return .atDocumentEnd
        }
    }
}

private func isJavaScriptResultEncodable(_ value: Any) -> Bool {
    switch value {
    case is NSNull, is NSNumber, is String:
        return true
    case let array as [Any]:
        return array.allSatisfy(isJavaScriptResultEncodable)
    case let dictionary as [String: Any]:
        return dictionary.values.allSatisfy(isJavaScriptResultEncodable)
    default:
        return false
    }
}
