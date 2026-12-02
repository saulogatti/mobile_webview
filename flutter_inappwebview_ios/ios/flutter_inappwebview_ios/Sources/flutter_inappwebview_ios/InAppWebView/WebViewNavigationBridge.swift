import Foundation
import Flutter
import WebKit

final class WebViewNavigationDecision {
    private var completion: ((WebViewNavigationPolicy) -> Void)?

    init(_ completion: @escaping (WebViewNavigationPolicy) -> Void) {
        self.completion = completion
    }

    func resolve(_ policy: WebViewNavigationPolicy) {
        let completion = self.completion
        self.completion = nil
        completion?(policy)
    }

    deinit {
        resolve(.cancel)
    }
}

final class WebViewNavigationBridge {
    private let api: WebViewNavigationFlutterApi
    private var pending: [ObjectIdentifier: WebViewNavigationDecision] = [:]

    init(binaryMessenger: FlutterBinaryMessenger, channelName: String) {
        api = WebViewNavigationFlutterApi(binaryMessenger: binaryMessenger, messageChannelSuffix: channelName)
    }

    func shouldOverrideUrlLoading(_ action: WKNavigationAction, decision: WebViewNavigationDecision) {
        requestDecision(decision) { reply in
            api.shouldOverrideUrlLoading(action: action.pigeonValue, completion: reply)
        }
    }

    func onNavigationResponse(_ response: WKNavigationResponse, decision: WebViewNavigationDecision) {
        requestDecision(decision) { reply in
            api.onNavigationResponse(response: response.pigeonValue, completion: reply)
        }
    }

    func onLoadEvent(_ event: WebViewLoadEvent, url: String?) {
        api.onLoadEvent(event: event, url: url) { _ in }
    }

    func onReceivedError(request: WebResourceRequest, error: WebResourceError) {
        let payload = WebViewResourceError(code: Int64(error.type), errorDescription: error.errorDescription)
        api.onReceivedError(request: request.pigeonValue, error: payload) { _ in }
    }

    func onReceivedHttpError(request: WebResourceRequest, errorResponse: WebResourceResponse) {
        api.onReceivedHttpError(request: request.pigeonValue, errorResponse: errorResponse.pigeonValue) { _ in }
    }

    func onUpdateVisitedHistory(url: String?, isReload: Bool?) {
        api.onUpdateVisitedHistory(url: url, isReload: isReload) { _ in }
    }

    func onPageCommitVisible(url: String?) {
        api.onPageCommitVisible(url: url) { _ in }
    }

    func onDidReceiveServerRedirectForProvisionalNavigation() {
        api.onDidReceiveServerRedirectForProvisionalNavigation { _ in }
    }

    func onWebContentProcessDidTerminate() {
        api.onWebContentProcessDidTerminate { _ in }
    }

    private func requestDecision(
        _ decision: WebViewNavigationDecision,
        send: (@escaping (Result<WebViewNavigationPolicy?, PigeonError>) -> Void) -> Void
    ) {
        let id = ObjectIdentifier(decision)
        pending[id] = decision
        send { [weak self, weak decision] result in
            guard let decision = decision, self?.pending.removeValue(forKey: id) === decision else { return }
            switch result {
            case .success(let policy):
                decision.resolve(policy ?? .cancel)
            case .failure:
                decision.resolve(.cancel)
            }
        }
    }

    func dispose() {
        let decisions = pending.values
        pending.removeAll()
        for decision in decisions {
            decision.resolve(.cancel)
        }
    }

    deinit {
        dispose()
    }
}

extension WebViewNavigationPolicy {
    var actionPolicy: WKNavigationActionPolicy {
        switch self {
        case .allow: return .allow
        case .cancel: return .cancel
        case .download: return .download
        }
    }

    var responsePolicy: WKNavigationResponsePolicy {
        switch self {
        case .allow: return .allow
        case .cancel: return .cancel
        case .download: return .download
        }
    }
}

private extension URLRequest {
    var pigeonNavigationRequest: WebViewNavigationRequest {
        WebViewNavigationRequest(
            url: url?.absoluteString,
            method: httpMethod,
            headers: allHTTPHeaderFields,
            body: httpBody.map(FlutterStandardTypedData.init(bytes:)),
            allowsCellularAccess: allowsCellularAccess,
            allowsConstrainedNetworkAccess: allowsConstrainedNetworkAccess,
            allowsExpensiveNetworkAccess: allowsExpensiveNetworkAccess,
            cachePolicy: Int64(exactly: cachePolicy.rawValue),
            httpShouldHandleCookies: httpShouldHandleCookies,
            httpShouldUsePipelining: httpShouldUsePipelining,
            networkServiceType: Int64(exactly: networkServiceType.rawValue),
            timeoutInterval: timeoutInterval,
            mainDocumentUrl: mainDocumentURL?.absoluteString,
            assumesHttp3Capable: assumesHTTP3Capable,
            attribution: Int64(exactly: attribution.rawValue)
        )
    }
}

extension WKFrameInfo {
    var pigeonValue: WebViewNavigationFrame {
        WebViewNavigationFrame(
            isMainFrame: isMainFrame,
            request: pluginRequest?.pigeonNavigationRequest,
            securityOrigin: WebViewSecurityOrigin(
                host: securityOrigin.host, port: Int64(securityOrigin.port), scheme: securityOrigin.protocol
            )
        )
    }
}

extension WKNavigationAction {
    var pigeonValue: WebViewNavigationAction {
        WebViewNavigationAction(
            request: request.pigeonNavigationRequest,
            isForMainFrame: targetFrame?.isMainFrame ?? false,
            navigationType: Int64(navigationType.rawValue),
            sourceFrame: sourceFrame.pigeonValue,
            targetFrame: targetFrame?.pigeonValue,
            shouldPerformDownload: shouldPerformDownload
        )
    }
}

private extension WKNavigationResponse {
    var pigeonValue: WebViewNavigationResponse {
        let http = response as? HTTPURLResponse
        return WebViewNavigationResponse(
            url: response.url?.absoluteString,
            mimeType: response.mimeType,
            suggestedFilename: response.suggestedFilename,
            textEncodingName: response.textEncodingName,
            expectedContentLength: response.expectedContentLength,
            headers: pigeonHeaders(http?.allHeaderFields),
            statusCode: http.map { Int64($0.statusCode) },
            isForMainFrame: isForMainFrame,
            canShowMimeType: canShowMIMEType
        )
    }
}

extension WebResourceRequest {
    var pigeonValue: WebViewResourceRequest {
        WebViewResourceRequest(
            url: url.absoluteString,
            headers: pigeonHeaders(headers),
            isRedirect: isRedirect,
            hasGesture: hasGesture,
            isForMainFrame: isForMainFrame,
            method: method
        )
    }
}

private extension WebResourceResponse {
    var pigeonValue: WebViewResourceResponse {
        WebViewResourceResponse(
            contentType: contentType,
            contentEncoding: contentEncoding,
            data: data.map(FlutterStandardTypedData.init(bytes:)),
            headers: pigeonHeaders(headers),
            statusCode: statusCode.map(Int64.init),
            reasonPhrase: reasonPhrase
        )
    }
}

func pigeonHeaders(_ fields: [AnyHashable: Any]?) -> [String: String]? {
    fields?.reduce(into: [String: String]()) { headers, field in
        if let name = field.key as? String {
            headers[name] = field.value as? String ?? String(describing: field.value)
        }
    }
}
