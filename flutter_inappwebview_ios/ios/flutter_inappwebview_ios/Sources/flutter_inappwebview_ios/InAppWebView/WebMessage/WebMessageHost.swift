import Foundation

final class WebMessageHost: WebMessageHostApi {
    private weak var webView: InAppWebView?

    init(webView: InAppWebView) {
        self.webView = webView
    }

    func createWebMessageChannel(completion: @escaping (Result<String?, Error>) -> Void) {
        guard let webView = webView else {
            completion(.success(nil))
            return
        }
        _ = webView.createWebMessageChannel { channel in
            completion(.success(channel?.id))
        }
    }

    func addWebMessageListener(registration: WebMessageListenerRegistration) throws {
        guard let webView = webView, let plugin = webView.plugin else {
            throw PigeonError(code: "web_view_unavailable", message: "The WebView is unavailable.", details: nil)
        }
        let listener = WebMessageListener(
            plugin: plugin,
            id: registration.id,
            jsObjectName: registration.jsObjectName,
            allowedOriginRules: Set(registration.allowedOriginRules)
        )
        do {
            try webView.addWebMessageListener(webMessageListener: listener)
        } catch let error as NSError {
            throw PigeonError(code: "WebViewChannelDelegate", message: error.domain, details: nil)
        }
    }

    func postWebMessage(message: WebMessageData, targetOrigin: String?, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let webView = webView else {
            completion(.failure(PigeonError(code: "web_view_unavailable", message: "The WebView is unavailable.", details: nil)))
            return
        }

        do {
            let nativeMessage = try message.nativeMessage(in: webView)
            try webView.postWebMessage(message: nativeMessage, targetOrigin: targetOrigin) { response in
                completeWebMessageOperation(response, completion: completion)
            }
        } catch let error as PigeonError {
            completion(.failure(error))
        } catch let error as NSError {
            completion(.failure(PigeonError(code: "WebViewChannelDelegate", message: error.domain, details: nil)))
        }
    }
}

func completeWebMessageOperation(_ response: Any?, completion: (Result<Void, Error>) -> Void) {
    if let error = response as? Error {
        completion(.failure(PigeonError(code: "web_message_failed", message: error.localizedDescription, details: nil)))
    } else {
        completion(.success(()))
    }
}
