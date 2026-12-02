import Flutter
import Foundation
import WebKit

final class WebViewOperationsHost: WebViewOperationsHostApi {
    private weak var webView: InAppWebView?

    init(webView: InAppWebView) {
        self.webView = webView
    }

    func clearFocus() {
        _ = webView?.clearFocus()
    }

    func requestFocus() -> Bool? {
        webView?.requestFocus()
    }

    func setInputMethodEnabled(enabled: Bool) {
        webView?.setInputMethodEnabled(enabled: enabled)
    }

    func hideInputMethod() {
        webView?.hideInputMethod()
    }

    func setContextMenu(contextMenu: [String: Any?]?) {
        webView?.contextMenu = contextMenu?.mapValues { $0 ?? NSNull() }
    }

    func getHitTestResult(completion: @escaping (Result<WebViewHitTestResult?, Error>) -> Void) {
        guard let webView = webView else { return completion(.success(nil)) }
        webView.getHitTestResult { result in
            completion(.success(result.pigeonValue))
        }
    }

    func getSelectedText(completion: @escaping (Result<String?, Error>) -> Void) {
        guard let webView = webView else { return completion(.success(nil)) }
        webView.getSelectedText { value, error in
            if let error = error {
                print(error.localizedDescription)
                return completion(.success(""))
            }
            completion(.success(value as? String))
        }
    }

    func requestFocusNodeHref(completion: @escaping (Result<WebViewFocusNode?, Error>) -> Void) {
        guard let webView = webView else { return completion(.success(nil)) }
        webView.requestFocusNodeHref { value, error in
            if let error = error { print(error.localizedDescription) }
            guard error == nil, let value = value else { return completion(.success(nil)) }
            completion(.success(WebViewFocusNode(
                url: value["url"] as? String,
                title: value["title"] as? String,
                src: value["src"] as? String
            )))
        }
    }

    func requestImageRef(completion: @escaping (Result<WebViewImageReference?, Error>) -> Void) {
        guard let webView = webView else { return completion(.success(nil)) }
        webView.requestImageRef { value, error in
            if let error = error { print(error.localizedDescription) }
            guard error == nil, let value = value else { return completion(.success(nil)) }
            completion(.success(WebViewImageReference(url: value["url"] as? String)))
        }
    }

    func isInFullscreen() -> Bool {
        webView?.fullscreenState == .inFullscreen
    }

    func getMetaThemeColor() -> String? {
        webView?.themeColor?.hexString
    }

    func takeScreenshot(
        configuration: [String: Any?]?,
        completion: @escaping (Result<FlutterStandardTypedData?, Error>) -> Void
    ) {
        guard let webView = webView else { return completion(.success(nil)) }
        webView.takeScreenshot(with: configuration, completionHandler: dataReply(completion))
    }

    func printCurrentPage(settings: [String: Any?]?) -> String? {
        guard let webView = webView else { return nil }
        let printSettings = PrintJobSettings()
        if let settings = settings {
            _ = printSettings.parse(settings: settings)
        }
        return webView.printCurrentPage(settings: printSettings)
    }

    func createPdf(
        configuration: [String: Any?]?,
        completion: @escaping (Result<FlutterStandardTypedData?, Error>) -> Void
    ) {
        guard let webView = webView else { return completion(.success(nil)) }
        webView.createPdf(configuration: configuration, completionHandler: dataReply(completion))
    }

    func createWebArchiveData(completion: @escaping (Result<FlutterStandardTypedData?, Error>) -> Void) {
        guard let webView = webView else { return completion(.success(nil)) }
        webView.createWebArchiveData(dataCompletionHandler: dataReply(completion))
    }

    private func dataReply(
        _ completion: @escaping (Result<FlutterStandardTypedData?, Error>) -> Void
    ) -> (Data?) -> Void {
        { data in completion(.success(data.map(FlutterStandardTypedData.init(bytes:)))) }
    }

    func saveWebArchive(filePath: String, autoname: Bool, completion: @escaping (Result<String?, Error>) -> Void) {
        guard let webView = webView else { return completion(.success(nil)) }
        webView.saveWebArchive(filePath: filePath, autoname: autoname) { path in
            completion(.success(path))
        }
    }

    func hasOnlySecureContent() -> Bool {
        webView?.hasOnlySecureContent ?? false
    }

    func isSecureContext(completion: @escaping (Result<Bool, Error>) -> Void) {
        guard let webView = webView else { return completion(.success(false)) }
        webView.isSecureContext { value in completion(.success(value)) }
    }

    func getCertificate() -> FlutterStandardTypedData? {
        webView?.getCertificate().map { FlutterStandardTypedData(bytes: $0.x509Certificate) }
    }

    func pauseTimers() {
        webView?.pauseTimers()
    }

    func resumeTimers() {
        webView?.resumeTimers()
    }

    func pauseAllMediaPlayback(completion: @escaping (Result<Void, Error>) -> Void) {
        guard let webView = webView else { return completion(.success(())) }
        webView.pauseAllMediaPlayback { completion(.success(())) }
    }

    func setAllMediaPlaybackSuspended(suspended: Bool, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let webView = webView else { return completion(.success(())) }
        webView.setAllMediaPlaybackSuspended(suspended) { completion(.success(())) }
    }

    func closeAllMediaPresentations(completion: @escaping (Result<Void, Error>) -> Void) {
        guard let webView = webView else { return completion(.success(())) }
        // Keep the callback form used by the WebKit implementation.
        webView.closeAllMediaPresentations { completion(.success(())) }
    }

    func requestMediaPlaybackState(completion: @escaping (Result<Int64?, Error>) -> Void) {
        guard let webView = webView else { return completion(.success(nil)) }
        webView.requestMediaPlaybackState { state in completion(.success(Int64(state.rawValue))) }
    }

    func getCameraCaptureState() -> Int64? {
        webView.map { Int64($0.cameraCaptureState.rawValue) }
    }

    func setCameraCaptureState(state: Int64, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let webView = webView else { return completion(.success(())) }
        let captureState = WKMediaCaptureState(rawValue: Int(state)) ?? .none
        webView.setCameraCaptureState(captureState) { completion(.success(())) }
    }

    func getMicrophoneCaptureState() -> Int64? {
        webView.map { Int64($0.microphoneCaptureState.rawValue) }
    }

    func setMicrophoneCaptureState(state: Int64, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let webView = webView else { return completion(.success(())) }
        let captureState = WKMediaCaptureState(rawValue: Int(state)) ?? .none
        webView.setMicrophoneCaptureState(captureState) { completion(.success(())) }
    }
}
