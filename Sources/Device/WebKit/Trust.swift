import Network

extension WKWebView {
    /// The certificates the page was served with: no page is loaded here.
    public var serverTrust: SecTrust? { nil }
}
