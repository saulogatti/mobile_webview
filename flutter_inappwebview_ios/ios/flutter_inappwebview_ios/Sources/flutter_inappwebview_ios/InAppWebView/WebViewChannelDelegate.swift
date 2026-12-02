//
//  WebViewChannelDelegate.swift
//  flutter_inappwebview
//
//  Created by Lorenzo Pichilli on 06/05/22.
//

import Foundation
import WebKit
import Flutter

public class WebViewChannelDelegate: Disposable {
    private var pigeonRegistration: (messenger: FlutterBinaryMessenger, suffix: String)?
    private var uiBridge: WebViewCallbackBridge<WebViewUiFlutterApi>?
    private var securityBridge: WebViewCallbackBridge<WebViewSecurityFlutterApi>?
    private var viewportApi: WebViewViewportFlutterApi?
    private(set) var javaScriptBridgeApi: JavaScriptBridgeFlutterApi?
    private(set) var navigationBridge: WebViewNavigationBridge?
    
    init(
        webView: InAppWebView,
        channelName: String,
        binaryMessenger: FlutterBinaryMessenger
    ) {
        WebMessageHostApiSetup.setUp(
            binaryMessenger: binaryMessenger,
            api: WebMessageHost(webView: webView),
            messageChannelSuffix: channelName
        )
        JavaScriptExecutionHostApiSetup.setUp(
            binaryMessenger: binaryMessenger,
            api: JavaScriptExecutionHost(webView: webView),
            messageChannelSuffix: channelName
        )
        WebViewNavigationHostApiSetup.setUp(
            binaryMessenger: binaryMessenger,
            api: WebViewNavigationHost(webView: webView),
            messageChannelSuffix: channelName
        )
        WebViewConfigurationHostApiSetup.setUp(
            binaryMessenger: binaryMessenger,
            api: WebViewConfigurationHost(webView: webView),
            messageChannelSuffix: channelName
        )
        WebViewViewportHostApiSetup.setUp(
            binaryMessenger: binaryMessenger,
            api: WebViewViewportHost(webView: webView),
            messageChannelSuffix: channelName
        )
        WebViewOperationsHostApiSetup.setUp(
            binaryMessenger: binaryMessenger,
            api: WebViewOperationsHost(webView: webView),
            messageChannelSuffix: channelName
        )
        uiBridge = WebViewCallbackBridge(
            api: WebViewUiFlutterApi(binaryMessenger: binaryMessenger, messageChannelSuffix: channelName)
        )
        securityBridge = WebViewCallbackBridge(
            api: WebViewSecurityFlutterApi(binaryMessenger: binaryMessenger, messageChannelSuffix: channelName)
        )
        viewportApi = WebViewViewportFlutterApi(binaryMessenger: binaryMessenger, messageChannelSuffix: channelName)
        pigeonRegistration = (messenger: binaryMessenger, suffix: channelName)
        javaScriptBridgeApi = JavaScriptBridgeFlutterApi(binaryMessenger: binaryMessenger, messageChannelSuffix: channelName)
        navigationBridge = WebViewNavigationBridge(binaryMessenger: binaryMessenger, channelName: channelName)
    }

    public func onLongPressHitTestResult(hitTestResult: HitTestResult) {
        uiBridge?.api.onLongPressHitTestResult(hitTestResult: hitTestResult.pigeonValue) { _ in }
    }
    
    public func onScrollChanged(x: Int, y: Int) {
        viewportApi?.onScrollChanged(x: Int64(x), y: Int64(y)) { _ in }
    }
    
    public func onContentSizeChanged(oldContentSize: CGSize, newContentSize: CGSize) {
        viewportApi?.onContentSizeChanged(
            oldWidth: Double(oldContentSize.width),
            oldHeight: Double(oldContentSize.height),
            newWidth: Double(newContentSize.width),
            newHeight: Double(newContentSize.height)
        ) { _ in }
    }
    
    public func onDownloadStarting(request: DownloadStartRequest) {
        uiBridge?.api.onDownloadStarting(request: request.pigeonValue) { _ in }
    }
    
    public func onCreateContextMenu(hitTestResult: HitTestResult) {
        uiBridge?.api.onCreateContextMenu(hitTestResult: hitTestResult.pigeonValue) { _ in }
    }
    
    public func onOverScrolled(x: Int, y: Int, clampedX: Bool, clampedY: Bool) {
        viewportApi?.onOverScrolled(x: Int64(x), y: Int64(y), clampedX: clampedX, clampedY: clampedY) { _ in }
    }
    
    public func onContextMenuActionItemClicked(id: Any, title: String) {
        guard let itemId = encodeContextMenuItemId(id) else { return }
        onContextMenuActionItemClicked(itemId: itemId.value, title: title)
    }

    func onContextMenuActionItemClicked(itemId: WebViewContextMenuItemId, title: String) {
        uiBridge?.api.onContextMenuActionItemClicked(id: itemId, title: title) { _ in }
    }
    
    public func onHideContextMenu() {
        uiBridge?.api.onHideContextMenu { _ in }
    }
    
    public func onEnterFullscreen() {
        uiBridge?.api.onEnterFullscreen { _ in }
    }
    
    public func onExitFullscreen() {
        uiBridge?.api.onExitFullscreen { _ in }
    }
    
    public class JsAlertCallback: BaseCallbackResult<JsAlertResponse> {}
    
    public func onJsAlert(url: URL?, message: String, isMainFrame: Bool, callback: JsAlertCallback) {
        let request = WebViewJavaScriptDialogRequest(url: url?.absoluteString, message: message, isMainFrame: isMainFrame)
        sendUiRequest(callback, decode: { $0?.alertResponse }) { api, completion in
            api.onJsAlert(request: request, completion: completion)
        }
    }
    
    public class JsConfirmCallback: BaseCallbackResult<JsConfirmResponse> {}
    
    public func onJsConfirm(url: URL?, message: String, isMainFrame: Bool, callback: JsConfirmCallback) {
        let request = WebViewJavaScriptDialogRequest(url: url?.absoluteString, message: message, isMainFrame: isMainFrame)
        sendUiRequest(callback, decode: { $0?.confirmResponse }) { api, completion in
            api.onJsConfirm(request: request, completion: completion)
        }
    }
    
    public class JsPromptCallback: BaseCallbackResult<JsPromptResponse> {}
    
    public func onJsPrompt(url: URL?, message: String, defaultValue: String?, isMainFrame: Bool, callback: JsPromptCallback) {
        let request = WebViewJavaScriptDialogRequest(
            url: url?.absoluteString,
            message: message,
            isMainFrame: isMainFrame,
            defaultValue: defaultValue
        )
        sendUiRequest(callback, decode: { $0?.promptResponse }) { api, completion in
            api.onJsPrompt(request: request, completion: completion)
        }
    }
    
    public class CreateWindowCallback: BaseCallbackResult<Bool> {
        var onDispose: (() -> Void)?
    }
    
    public func onCreateWindow(createWindowAction: CreateWindowAction, callback: CreateWindowCallback) {
        sendUiRequest(callback, onDispose: callback.onDispose, decode: { $0 ?? false }) { api, completion in
            api.onCreateWindow(request: createWindowAction.pigeonValue, completion: completion)
        }
    }
    
    public func onCloseWindow() {
        uiBridge?.api.onCloseWindow { _ in }
    }
    
    public func onConsoleMessage(message: String, messageLevel: Int) {
        uiBridge?.api.onConsoleMessage(message: message, messageLevel: Int64(messageLevel)) { _ in }
    }
    
    public func onProgressChanged(progress: Int) {
        uiBridge?.api.onProgressChanged(progress: Int64(progress)) { _ in }
    }
    
    public func onTitleChanged(title: String?) {
        uiBridge?.api.onTitleChanged(title: title) { _ in }
    }
    
    public class PermissionRequestCallback: BaseCallbackResult<PermissionResponse> {}
    
    public func onPermissionRequest(request: PermissionRequest, callback: PermissionRequestCallback) {
        guard let securityBridge = securityBridge, let request = request.pigeonValue else {
            callback.notImplemented()
            return
        }
        securityBridge.request(callback, decode: { $0.map { PermissionResponse(resources: [], action: Int($0)) } }) {
            api, completion in
            api.onPermissionRequest(request: request, completion: completion)
        }
    }
    
    public func onLoadStart(url: String?) {
        navigationBridge?.onLoadEvent(.started, url: url)
    }

    public func onLoadStop(url: String?) {
        navigationBridge?.onLoadEvent(.stopped, url: url)
    }

    public func onUpdateVisitedHistory(url: String?, isReload: Bool?) {
        navigationBridge?.onUpdateVisitedHistory(url: url, isReload: isReload)
    }
    
    public func onReceivedError(request: WebResourceRequest, error: WebResourceError) {
        navigationBridge?.onReceivedError(request: request, error: error)
    }
    
    public func onReceivedHttpError(request: WebResourceRequest, errorResponse: WebResourceResponse) {
        navigationBridge?.onReceivedHttpError(request: request, errorResponse: errorResponse)
    }
    
    public class ReceivedHttpAuthRequestCallback: BaseCallbackResult<HttpAuthResponse> {}
    
    public func onReceivedHttpAuthRequest(challenge: HttpAuthenticationChallenge, callback: ReceivedHttpAuthRequestCallback) {
        sendAuthenticationRequest(callback, prepare: { challenge.pigeonValue }, decode: { $0?.nativeValue }) {
            api, payload, completion in
            api.onReceivedHttpAuthRequest(challenge: payload, completion: completion)
        }
    }
    
    public class ReceivedServerTrustAuthRequestCallback: BaseCallbackResult<ServerTrustAuthResponse> {}
    
    public func onReceivedServerTrustAuthRequest(challenge: ServerTrustChallenge, callback: ReceivedServerTrustAuthRequestCallback) {
        sendAuthenticationRequest(
            callback,
            prepare: { challenge.protectionSpace.pigeonValue },
            decode: { $0.map { ServerTrustAuthResponse(action: Int($0)) } }
        ) { api, payload, completion in
            api.onReceivedServerTrustAuthRequest(protectionSpace: payload, completion: completion)
        }
    }
    
    public class ReceivedClientCertRequestCallback: BaseCallbackResult<ClientCertResponse> {}
    
    public func onReceivedClientCertRequest(challenge: ClientCertChallenge, callback: ReceivedClientCertRequestCallback) {
        sendAuthenticationRequest(
            callback,
            prepare: { challenge.protectionSpace.pigeonValue },
            decode: { $0?.nativeValue }
        ) { api, payload, completion in
            api.onReceivedClientCertRequest(protectionSpace: payload, completion: completion)
        }
    }
    
    public func onZoomScaleChanged(newScale: Float, oldScale: Float) {
        viewportApi?.onZoomScaleChanged(oldScale: Double(oldScale), newScale: Double(newScale)) { _ in }
    }
    
    public func onPageCommitVisible(url: String?) {
        navigationBridge?.onPageCommitVisible(url: url)
    }
    
    public class LoadResourceWithCustomSchemeCallback: BaseCallbackResult<CustomSchemeResponse> {}
    
    public func onLoadResourceWithCustomScheme(request: WebResourceRequest, callback: LoadResourceWithCustomSchemeCallback) {
        sendUiRequest(callback, decode: { $0?.nativeValue }) { api, completion in
            api.onLoadResourceWithCustomScheme(request: request.pigeonValue, completion: completion)
        }
    }
    
    public class ShouldAllowDeprecatedTLSCallback: BaseCallbackResult<Bool> {}
    
    public func shouldAllowDeprecatedTLS(challenge: URLAuthenticationChallenge, callback: ShouldAllowDeprecatedTLSCallback) {
        sendAuthenticationRequest(callback, prepare: { challenge.pigeonValue }, decode: { $0 ?? false }) {
            api, payload, completion in
            api.shouldAllowDeprecatedTLS(challenge: payload, completion: completion)
        }
    }

    private func sendAuthenticationRequest<Payload, WireResponse, Response>(
        _ callback: BaseCallbackResult<Response>,
        prepare: @escaping () -> Payload,
        decode: @escaping (WireResponse?) -> Response?,
        send: @escaping (WebViewSecurityFlutterApi, Payload, @escaping (Result<WireResponse?, PigeonError>) -> Void) -> Void
    ) {
        guard let securityBridge = securityBridge else {
            callback.notImplemented()
            return
        }
        // Reading certificate metadata may evaluate trust, so build this payload off the main thread.
        securityBridge.request(callback, prepare: prepare, decode: decode, send: send)
    }
    
    public func onWebContentProcessDidTerminate() {
        navigationBridge?.onWebContentProcessDidTerminate()
    }
    
    public func onDidReceiveServerRedirectForProvisionalNavigation() {
        navigationBridge?.onDidReceiveServerRedirectForProvisionalNavigation()
    }
    
    public func onCameraCaptureStateChanged(oldState: WKMediaCaptureState?, newState: WKMediaCaptureState?) {
        securityBridge?.api.onCameraCaptureStateChanged(
            oldState: oldState.map { Int64($0.rawValue) },
            newState: newState.map { Int64($0.rawValue) }
        ) { _ in }
    }
    
    public func onMicrophoneCaptureStateChanged(oldState: WKMediaCaptureState?, newState: WKMediaCaptureState?) {
        securityBridge?.api.onMicrophoneCaptureStateChanged(
            oldState: oldState.map { Int64($0.rawValue) },
            newState: newState.map { Int64($0.rawValue) }
        ) { _ in }
    }
    
    public class PrintRequestCallback: BaseCallbackResult<Bool> {}
    
    public func onPrintRequest(url: URL?, printJobId: String?, callback: PrintRequestCallback) {
        sendUiRequest(callback, decode: { $0 ?? false }) { api, completion in
            api.onPrintRequest(url: url?.absoluteString, printJobId: printJobId, completion: completion)
        }
    }

    private func sendUiRequest<WireResponse, Response>(
        _ callback: BaseCallbackResult<Response>,
        onDispose: (() -> Void)? = nil,
        decode: @escaping (WireResponse?) -> Response?,
        send: (WebViewUiFlutterApi, @escaping (Result<WireResponse?, PigeonError>) -> Void) -> Void
    ) {
        guard let uiBridge = uiBridge else {
            callback.notImplemented()
            return
        }
        uiBridge.request(callback, onDispose: onDispose, decode: decode, send: send)
    }
    
    public func dispose() {
        let uiBridge = self.uiBridge
        let securityBridge = self.securityBridge
        self.uiBridge = nil
        self.securityBridge = nil
        uiBridge?.dispose()
        securityBridge?.dispose()
        viewportApi = nil
        javaScriptBridgeApi = nil
        let bridge = navigationBridge
        navigationBridge = nil
        bridge?.dispose()
        if let registration = pigeonRegistration {
            WebMessageHostApiSetup.setUp(
                binaryMessenger: registration.messenger,
                api: nil,
                messageChannelSuffix: registration.suffix
            )
            JavaScriptExecutionHostApiSetup.setUp(
                binaryMessenger: registration.messenger,
                api: nil,
                messageChannelSuffix: registration.suffix
            )
            WebViewNavigationHostApiSetup.setUp(
                binaryMessenger: registration.messenger,
                api: nil,
                messageChannelSuffix: registration.suffix
            )
            WebViewConfigurationHostApiSetup.setUp(
                binaryMessenger: registration.messenger,
                api: nil,
                messageChannelSuffix: registration.suffix
            )
            WebViewViewportHostApiSetup.setUp(
                binaryMessenger: registration.messenger,
                api: nil,
                messageChannelSuffix: registration.suffix
            )
            WebViewOperationsHostApiSetup.setUp(
                binaryMessenger: registration.messenger,
                api: nil,
                messageChannelSuffix: registration.suffix
            )
            pigeonRegistration = nil
        }
    }
    
    deinit {
        debugPrint("WebViewChannelDelegate - dealloc")
        dispose()
    }
}
