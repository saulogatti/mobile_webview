import Foundation
import Flutter

final class WebViewNavigationHost: WebViewNavigationHostApi {
    private weak var webView: InAppWebView?

    init(webView: InAppWebView) {
        self.webView = webView
    }

    func loadUrl(request: WebViewNavigationRequest, allowingReadAccessTo: String?) {
        webView?.loadUrl(
            urlRequest: URLRequest(fromNavigationRequest: request),
            allowingReadAccessTo: allowingReadAccessTo.flatMap { URL(string: $0) }
        )
    }

    func postUrl(url: String, postData: FlutterStandardTypedData) throws {
        guard let webView = webView else { return }
        guard let url = URL(string: url) else { throw invalidNavigationUrl("url") }
        webView.postUrl(url: url, postData: postData.data)
    }

    func loadData(data: String, mimeType: String, encoding: String, baseUrl: String, allowingReadAccessTo: String?) throws {
        guard let webView = webView else { return }
        guard let baseURL = URL(string: baseUrl) else { throw invalidNavigationUrl("baseUrl") }
        webView.loadData(
            data: data,
            mimeType: mimeType,
            encoding: encoding,
            baseUrl: baseURL,
            allowingReadAccessTo: allowingReadAccessTo.flatMap { URL(string: $0) }
        )
    }

    func loadFile(assetFilePath: String) throws {
        do {
            try webView?.loadFile(assetFilePath: assetFilePath)
        } catch let error as NSError {
            throw PigeonError(code: "WebViewChannelDelegate", message: error.domain, details: nil)
        }
    }

    func loadSimulatedRequest(
        request: WebViewNavigationRequest,
        data: FlutterStandardTypedData,
        response: WebViewSimulatedResponse?
    ) throws {
        guard let webView = webView else { return }
        let nativeRequest = URLRequest(fromNavigationRequest: request)
        if let response = response {
            guard let nativeResponse = URLResponse(fromSimulatedResponse: response) else {
                throw invalidNavigationUrl("response.url")
            }
            webView.loadSimulatedRequest(nativeRequest, response: nativeResponse, responseData: data.data)
        } else {
            webView.loadSimulatedRequest(nativeRequest, responseHTML: String(decoding: data.data, as: UTF8.self))
        }
    }

    func reload() {
        webView?.reload()
    }

    func reloadFromOrigin() {
        webView?.reloadFromOrigin()
    }

    func goBack() {
        webView?.goBack()
    }

    func canGoBack() -> Bool {
        return webView?.canGoBack ?? false
    }

    func goForward() {
        webView?.goForward()
    }

    func canGoForward() -> Bool {
        return webView?.canGoForward ?? false
    }

    func goBackOrForward(steps: Int64) {
        guard let steps = Int(exactly: steps) else { return }
        webView?.goBackOrForward(steps: steps)
    }

    func canGoBackOrForward(steps: Int64) -> Bool {
        guard let steps = Int(exactly: steps) else { return false }
        return webView?.canGoBackOrForward(steps: steps) ?? false
    }

    func stopLoading() {
        webView?.stopLoading()
    }

    func isLoading() -> Bool {
        return webView?.isLoading ?? false
    }

    func getCopyBackForwardList() -> WebViewHistorySnapshot? {
        return webView?.navigationHistorySnapshot()
    }

    func getUrl() -> String? {
        return webView?.url?.absoluteString
    }

    func getOriginalUrl() -> String? {
        return webView?.getOriginalUrl()?.absoluteString
    }

    func getTitle() -> String? {
        return webView?.title
    }

    func getProgress() -> Int64? {
        return webView.map { Int64($0.estimatedProgress * 100) }
    }

    func saveState() -> FlutterStandardTypedData? {
        return webView?.saveState().map(FlutterStandardTypedData.init(bytes:))
    }

    func restoreState(state: FlutterStandardTypedData?) -> Bool {
        guard let webView = webView, let data = state?.data, !data.isEmpty else { return false }
        webView.restoreState(state: data)
        return true
    }

    private func invalidNavigationUrl(_ field: String) -> PigeonError {
        return PigeonError(code: "invalid_url", message: "Invalid URL in \(field).", details: nil)
    }
}
