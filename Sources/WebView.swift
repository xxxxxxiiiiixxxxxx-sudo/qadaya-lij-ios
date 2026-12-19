import SwiftUI
import WebKit

/// غلاف SwiftUI حول WKWebView:
/// - يفتح روابط موقع المجلة داخل التطبيق.
/// - يحوّل الروابط الخارجية (ASJP، DOAJ، DOI…) إلى Safari.
/// - يدعم السحب للتحديث وإيماءات الرجوع، ويبلّغ عن حالة التحميل والخطأ.
struct WebView: UIViewRepresentable {
    let url: URL
    @Binding var isLoading: Bool
    @Binding var didError: Bool

    /// يُسمح بالتنقّل داخل التطبيق على نطاق المجلة ونطاقاته الفرعية فقط.
    static let allowedHostSuffix = "qadaya-lugawiyat.dz"

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.defaultWebpagePreferences.allowsContentJavaScript = true

        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = true
        web.scrollView.contentInsetAdjustmentBehavior = .never

        let refresh = UIRefreshControl()
        refresh.addTarget(context.coordinator,
                          action: #selector(Coordinator.reload(_:)),
                          for: .valueChanged)
        web.scrollView.refreshControl = refresh

        context.coordinator.web = web
        web.load(URLRequest(url: url))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let parent: WebView
        weak var web: WKWebView?
        init(_ parent: WebView) { self.parent = parent }

        @objc func reload(_ sender: UIRefreshControl) { web?.reload() }

        func webView(_ web: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            parent.isLoading = true
            parent.didError = false
        }

        func webView(_ web: WKWebView, didFinish navigation: WKNavigation!) {
            parent.isLoading = false
            web.scrollView.refreshControl?.endRefreshing()
        }

        func webView(_ web: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handleFailure(web, error)
        }

        func webView(_ web: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handleFailure(web, error)
        }

        private func handleFailure(_ web: WKWebView, _ error: Error) {
            parent.isLoading = false
            web.scrollView.refreshControl?.endRefreshing()
            // تجاهل الإلغاء الناتج عن فتح رابط خارجي أو طلب استُبدل بآخر.
            let code = (error as NSError).code
            if code == NSURLErrorCancelled { return }
            parent.didError = true
        }

        /// يبقي موقع المجلة داخل التطبيق ويرسل ما عداه إلى Safari.
        func webView(_ web: WKWebView,
                     decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let target = action.request.url else { decisionHandler(.allow); return }
            let scheme = target.scheme?.lowercased() ?? ""

            if scheme == "http" || scheme == "https" {
                if WebView.isJournalHost(target) {
                    decisionHandler(.allow)
                } else {
                    UIApplication.shared.open(target)
                    decisionHandler(.cancel)
                }
            } else {
                // mailto: / tel: وغيرها
                if UIApplication.shared.canOpenURL(target) {
                    UIApplication.shared.open(target)
                }
                decisionHandler(.cancel)
            }
        }

        /// الروابط التي تُفتح في نافذة جديدة (target=_blank).
        func webView(_ web: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let target = action.request.url {
                if WebView.isJournalHost(target) {
                    web.load(action.request)
                } else {
                    UIApplication.shared.open(target)
                }
            }
            return nil
        }
    }

    static func isJournalHost(_ url: URL) -> Bool {
        let host = url.host?.lowercased() ?? ""
        return host == allowedHostSuffix || host.hasSuffix("." + allowedHostSuffix)
    }
}
