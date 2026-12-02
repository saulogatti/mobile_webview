import Foundation
import Flutter

final class WebMessagePortHost: WebMessagePortHostApi {
    private weak var channel: WebMessageChannel?
    private let binaryMessenger: FlutterBinaryMessenger
    private let channelId: String
    private let events: WebMessageFlutterApi

    init(channel: WebMessageChannel, binaryMessenger: FlutterBinaryMessenger) {
        self.channel = channel
        self.binaryMessenger = binaryMessenger
        channelId = channel.id
        events = WebMessageFlutterApi(binaryMessenger: binaryMessenger, messageChannelSuffix: channel.id)
        WebMessagePortHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: self, messageChannelSuffix: channel.id)
    }

    func setWebMessageCallback(index: Int64, completion: @escaping (Result<Void, Error>) -> Void) {
        perform(index: index, completion: completion) { port, _, reply in
            try port.setWebMessageCallback(completionHandler: reply)
        }
    }

    func postMessage(index: Int64, message: WebMessageData, completion: @escaping (Result<Void, Error>) -> Void) {
        perform(index: index, completion: completion) { port, webView, reply in
            try port.postMessage(message: message.nativeMessage(in: webView), completionHandler: reply)
        }
    }

    func close(index: Int64, completion: @escaping (Result<Void, Error>) -> Void) {
        perform(index: index, completion: completion) { port, _, reply in
            try port.close(completionHandler: reply)
        }
    }

    private func perform(
        index: Int64,
        completion: @escaping (Result<Void, Error>) -> Void,
        operation: (WebMessagePort, InAppWebView, @escaping (Any?) -> Void) throws -> Void
    ) {
        guard let channel = channel, let webView = channel.webView else {
            completion(.failure(PigeonError(code: "WebMessageChannel", message: "The web message channel is unavailable.", details: nil)))
            return
        }
        do {
            let port = try channel.port(at: index)
            try operation(port, webView) { response in
                completeWebMessageOperation(response, completion: completion)
            }
        } catch let error as PigeonError {
            completion(.failure(error))
        } catch let error as NSError {
            completion(.failure(PigeonError(code: "WebMessageChannel", message: error.domain, details: nil)))
        }
    }

    func onMessage(index: Int64, message: [String: Any]) {
        guard let channel = channel, let port = try? channel.port(at: index),
              port.isStarted, !port.isClosed, !port.isTransferred,
              let payload = decodeWebMessagePayload(message) else {
            return
        }
        events.onMessage(index: index, payload: payload) { _ in }
    }

    func dispose() {
        WebMessagePortHostApiSetup.setUp(binaryMessenger: binaryMessenger, api: nil, messageChannelSuffix: channelId)
        channel = nil
    }
}
