import Foundation
import Flutter
import WebKit

final class WebMessageListenerHost: WebMessageListenerHostApi {
    private weak var listener: WebMessageListener?
    private let messenger: FlutterBinaryMessenger
    private let listenerId: String
    private let events: WebMessageListenerFlutterApi
    private var replyFrames: [String: WKFrameInfo] = [:]

    init(listener: WebMessageListener, messenger: FlutterBinaryMessenger) {
        self.listener = listener
        self.messenger = messenger
        listenerId = listener.id
        events = WebMessageListenerFlutterApi(binaryMessenger: messenger, messageChannelSuffix: listener.id)
        WebMessageListenerHostApiSetup.setUp(binaryMessenger: messenger, api: self, messageChannelSuffix: listener.id)
    }

    func onPostMessage(message: [String: Any], sourceOrigin: URL?, frame: WKFrameInfo, replyTarget: String) {
        guard replyTarget.utf8.count == 32,
              let payload = decodeWebMessagePayload(message) else { return }
        if replyFrames[replyTarget] == nil {
            replyFrames[replyTarget] = frame
        }
        events.onPostMessage(
            payload: payload,
            sourceOrigin: sourceOrigin?.absoluteString,
            isMainFrame: frame.isMainFrame,
            replyTarget: replyTarget
        ) { _ in }
    }

    func postReply(replyTarget: String?, payload: WebMessagePayload, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let listener = listener, let webView = listener.webView else {
            completion(.failure(replyUnavailable()))
            return
        }
        guard webView.settings?.applePayAPIEnabled != true else {
            completion(.failure(PigeonError(code: "web_message_failed", message: "JavaScript evaluation is disabled when Apple Pay is enabled", details: nil)))
            return
        }
        let frame = replyTarget.flatMap { replyFrames[$0] }
        if replyTarget != nil && frame == nil {
            completion(.failure(replyUnavailable()))
            return
        }

        do {
            let message = try payload.nativeMessage()
            let jsObjectName = Util.javaScriptStringLiteral(listener.jsObjectName)
            let target = replyTarget.map(Util.javaScriptStringLiteral) ?? "null"
            let source = """
            (function() {
                var listener = window[\(jsObjectName)];
                var target = \(target);
                if (listener == null || (target !== null && listener._replyTarget !== target)) {
                    return false;
                }
                var event = {data: \(message.jsData)};
                if (listener.onmessage != null) {
                    listener.onmessage(event);
                }
                for (var callback of listener.listeners) {
                    callback(event);
                }
                return true;
            })();
            """
            webView.evaluateJavaScript(source, frame: frame, contentWorld: .page) { [weak self] result in
                switch result {
                case .success(let value):
                    if let replyTarget = replyTarget, (value as? Bool) != true {
                        self?.replyFrames.removeValue(forKey: replyTarget)
                        completion(.failure(replyUnavailable()))
                    } else {
                        completion(.success(()))
                    }
                case .failure(let error):
                    completeWebMessageOperation(error, completion: completion)
                }
            }
        } catch {
            completion(.failure(error))
        }
    }

    func invalidateReplyTargets() {
        replyFrames.removeAll()
    }

    func dispose() {
        WebMessageListenerHostApiSetup.setUp(binaryMessenger: messenger, api: nil, messageChannelSuffix: listenerId)
        invalidateReplyTargets()
        listener = nil
    }
}

private func replyUnavailable() -> PigeonError {
    PigeonError(code: "web_message_reply_unavailable", message: "The original JavaScript reply target is unavailable.", details: nil)
}
