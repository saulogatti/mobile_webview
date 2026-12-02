import Foundation

final class WebViewViewportHost: WebViewViewportHostApi {
    private weak var webView: InAppWebView?

    init(webView: InAppWebView) {
        self.webView = webView
    }

    func scrollTo(x: Int64, y: Int64, animated: Bool) {
        webView?.scrollTo(x: Int(x), y: Int(y), animated: animated)
    }

    func scrollBy(x: Int64, y: Int64, animated: Bool) {
        webView?.scrollBy(x: Int(x), y: Int(y), animated: animated)
    }

    func getScrollX() -> Int64? {
        scrollOffset(\.x)
    }

    func getScrollY() -> Int64? {
        scrollOffset(\.y)
    }

    private func scrollOffset(_ component: KeyPath<CGPoint, CGFloat>) -> Int64? {
        guard let offset = webView?.scrollView.contentOffset[keyPath: component] else {
            return nil
        }
        return Int64(exactly: offset.rounded(.towardZero))
    }

    func canScrollVertically() -> Bool {
        webView?.canScrollVertically() ?? false
    }

    func canScrollHorizontally() -> Bool {
        webView?.canScrollHorizontally() ?? false
    }

    func getContentHeight() -> Int64? {
        webView?.getContentHeight()
    }

    func getContentWidth() -> Int64? {
        webView?.getContentWidth()
    }

    func zoomBy(zoomFactor: Double, animated: Bool) throws {
        guard let webView = webView else { return }
        let factor = Float(zoomFactor)
        guard factor.isFinite && factor > 0 else {
            throw PigeonError(
                code: "invalid_zoom_factor",
                message: "Zoom factor must be finite and greater than zero.",
                details: nil
            )
        }
        webView.zoomBy(zoomFactor: factor, animated: animated)
    }

    func getZoomScale() -> Double? {
        webView.map { Double($0.getZoomScale()) }
    }
}
