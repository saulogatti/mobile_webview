import Foundation

final class WebViewConfigurationHost: WebViewConfigurationHostApi {
    private weak var webView: InAppWebView?

    init(webView: InAppWebView) {
        self.webView = webView
    }

    func setSettings(settings: [String: Any?]) throws {
        guard let webView = webView else { return }
        let settingsMap = settings.mapValues { $0 ?? NSNull() }
        do {
            if let browser = webView.inAppBrowserDelegate as? InAppBrowserWebViewController {
                let browserSettings = InAppBrowserSettings()
                _ = browserSettings.parse(settings: settingsMap)
                try browser.setSettings(newSettings: browserSettings, newSettingsMap: settingsMap)
            } else {
                try webView.setSettings(settingsMap: settingsMap)
            }
        } catch {
            throw PigeonError(code: "invalid_settings", message: error.localizedDescription, details: nil)
        }
    }

    func getSettings() -> [String: Any?]? {
        if let browser = webView?.inAppBrowserDelegate as? InAppBrowserWebViewController {
            return browser.getSettings()
        }
        return webView?.getSettings()
    }

    func injectCSSCode(source: String) {
        webView?.injectCSSCode(source: source)
    }

    func injectCSSFileFromUrl(urlFile: String, attributes: CSSLinkAttributes?) {
        webView?.injectCSSFileFromUrl(urlFile: urlFile, attributes: attributes)
    }
}
