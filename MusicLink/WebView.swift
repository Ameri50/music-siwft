import SwiftUI
import UIKit
import WebKit

struct WebView: UIViewRepresentable {
    enum Content {
        case url(URL)
        case youtube(id: String)

        var key: String {
            switch self {
            case .url(let url): return url.absoluteString
            case .youtube(let id): return "youtube:\(id)"
            }
        }
    }

    let content: Content

    final class Coordinator {
        var lastLoaded: String?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        // Google bloquea su OAuth en webviews; con UA de Safari el "Continuar con Google" de Spotify sí abre.
        webView.customUserAgent = Self.safariUserAgent

        context.coordinator.lastLoaded = content.key
        load(content, in: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard context.coordinator.lastLoaded != content.key else { return }
        context.coordinator.lastLoaded = content.key
        load(content, in: webView)
    }

    private func load(_ content: Content, in webView: WKWebView) {
        switch content {
        case .url(let url):
            var request = URLRequest(url: url)
            if url.host?.contains("youtube") == true {
                request.setValue("https://www.youtube.com/", forHTTPHeaderField: "Referer")
            }
            webView.load(request)
        case .youtube(let id):
            webView.loadHTMLString(Self.youtubeHTML(id: id), baseURL: URL(string: "https://descargar-music.vercel.app/"))
        }
    }

    private static var safariUserAgent: String {
        let system = UIDevice.current.systemVersion
        let osVersion = system.replacingOccurrences(of: ".", with: "_")
        return "Mozilla/5.0 (iPhone; CPU iPhone OS \(osVersion) like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/\(system) Mobile/15E148 Safari/604.1"
    }

    private static func youtubeHTML(id: String) -> String {
        """
        <!doctype html>
        <html>
        <head>
        <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, viewport-fit=cover">
        <style>
          html, body { margin: 0; padding: 0; height: 100%; background: #000; }
          .frame { position: absolute; inset: 0; }
          iframe { width: 100%; height: 100%; border: 0; }
        </style>
        </head>
        <body>
        <div class="frame">
          <iframe
            src="https://www.youtube.com/embed/\(id)?playsinline=1&rel=0"
            title="YouTube"
            allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"
            allowfullscreen>
          </iframe>
        </div>
        </body>
        </html>
        """
    }
}