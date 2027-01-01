// WebKit's stub, beyond its empty values (docs/proposals/ios-apple-stubs.md, kind B): there is no web engine here.
//
//   shows  a picture (a drawing in SVG too) that is a local file, made as wide as the web view where it is wider, as iOS fits a page;
//          any other page stays empty
//   keeps  the address asked for
//   calls  the navigation delegate's start, commit and finish for a page that needs no network
import AppleStubs
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import UIKit

enum Behaviour {
    static func value(_ symbol: String, _ arguments: [Any]) -> Any? {
        switch symbol {
        case "WebKit.WKWebView.load(_:)": return open((arguments.last as? URLRequest)?.url, arguments)
        case "WebKit.WKWebView.loadFileURL(_:allowingReadAccessTo:)": return open(arguments.dropFirst().first as? URL, arguments)
        case "WebKit.WKWebView.loadHTMLString(_:baseURL:)": return open(URL(string: "about:blank"), arguments)
        case "WebKit.WKWebView.reload()": return open((arguments.first as? WKWebView).flatMap { $0._stubValues.stored("WKWebView.url") as? URL }, arguments)
        default: return nil
        }
    }
    static func call(_ symbol: String, _ arguments: [Any]) {}

    private static func open(_ url: URL?, _ arguments: [Any]) -> WKNavigation? {
        guard Thread.isMainThread, let url, let view = arguments.first as? WKWebView else { return nil }
        nonisolated(unsafe) let page = view
        return MainActor.assumeIsolated {
            let navigation = WKNavigation()
            page._stubValues.set("WKWebView.url", url as URL?)
            page.subviews.compactMap { $0 as? WebPicture }.forEach { $0.removeFromSuperview() }
            guard url.isFileURL || url.scheme == "about" else { return navigation }
            if url.isFileURL, ["svg", "png", "jpg", "jpeg", "gif", "webp"].contains(url.pathExtension.lowercased()), let image = UIImage(contentsOfFile: url.path) {
                let picture = WebPicture(image: image)
                page.addSubview(picture)
                picture.translatesAutoresizingMaskIntoConstraints = false
                var held = [picture.leadingAnchor.constraint(equalTo: page.leadingAnchor), picture.topAnchor.constraint(equalTo: page.topAnchor)]
                if image.size.width > 0 {
                    held += [picture.widthAnchor.constraint(equalTo: page.widthAnchor), picture.heightAnchor.constraint(equalTo: picture.widthAnchor, multiplier: image.size.height / image.size.width)]
                }
                NSLayoutConstraint.activate(held)
            }
            Callback.later {
                MainActor.assumeIsolated {
                    page._stubValues.set("WKWebView.estimatedProgress", 1.0)
                    page.navigationDelegate?.webView(page, didStartProvisionalNavigation: navigation)
                    page.navigationDelegate?.webView(page, didCommit: navigation)
                    page.navigationDelegate?.webView(page, didFinish: navigation)
                }
            }
            return navigation
        }
    }
}

private final class WebPicture: UIImageView {}
