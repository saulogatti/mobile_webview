import Foundation

final class WebViewCallbackBridge<Api> {
    let api: Api
    private var pending: [UUID: () -> Void] = [:]

    init(api: Api) {
        self.api = api
    }

    func request<WireResponse, Response>(
        _ callback: BaseCallbackResult<Response>,
        onDispose: (() -> Void)? = nil,
        decode: @escaping (WireResponse?) -> Response?,
        send: (Api, @escaping (Result<WireResponse?, PigeonError>) -> Void) -> Void
    ) {
        let (_, reply) = register(callback, onDispose: onDispose, decode: decode)
        send(api, reply)
    }

    func request<Payload, WireResponse, Response>(
        _ callback: BaseCallbackResult<Response>,
        prepare: @escaping () -> Payload,
        decode: @escaping (WireResponse?) -> Response?,
        send: @escaping (Api, Payload, @escaping (Result<WireResponse?, PigeonError>) -> Void) -> Void
    ) {
        let (id, reply) = register(callback, onDispose: nil, decode: decode)
        DispatchQueue.global().async { [weak self] in
            let payload = prepare()
            DispatchQueue.main.async { [weak self] in
                guard let self = self, self.pending[id] != nil else { return }
                send(self.api, payload, reply)
            }
        }
    }

    private func register<WireResponse, Response>(
        _ callback: BaseCallbackResult<Response>,
        onDispose: (() -> Void)?,
        decode: @escaping (WireResponse?) -> Response?
    ) -> (UUID, (Result<WireResponse?, PigeonError>) -> Void) {
        let id = UUID()
        pending[id] = { [callback] in
            if let onDispose = onDispose {
                onDispose()
            } else {
                callback.error("webview_disposed", "The WebView was disposed.", nil)
            }
        }
        let reply: (Result<WireResponse?, PigeonError>) -> Void = { [weak self, weak callback] result in
            guard let callback = callback, self?.pending.removeValue(forKey: id) != nil else { return }
            switch result {
            case .success(let response):
                callback.resolve(decode(response))
            case .failure(let error) where error.code == "channel-error":
                callback.notImplemented()
            case .failure(let error):
                callback.error(error.code, error.message, error.details)
            }
        }
        return (id, reply)
    }

    func dispose() {
        let cancellations = pending.values
        pending.removeAll()
        for cancel in cancellations {
            cancel()
        }
    }
}
