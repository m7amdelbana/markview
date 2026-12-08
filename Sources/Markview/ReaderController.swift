import AppKit
import SwiftUI
import UniformTypeIdentifiers
import WebKit

/// Where the bundled renderer (HTML, JavaScript, CSS) lives.
enum RendererResources {
    static let directory: URL = {
        let fileManager = FileManager.default
        func hasIndex(_ url: URL) -> Bool {
            fileManager.fileExists(atPath: url.appendingPathComponent("index.html").path)
        }
        // Inside Markview.app
        if let bundled = Bundle.main.resourceURL?.appendingPathComponent("Renderer"), hasIndex(bundled) {
            return bundled
        }
        // `swift run` from a checkout: walk up from the executable to the repository.
        var folder = Bundle.main.executableURL?.deletingLastPathComponent()
        for _ in 0..<6 {
            guard let current = folder else { break }
            let candidate = current.appendingPathComponent("Resources/Renderer")
            if hasIndex(candidate) { return candidate }
            folder = current.deletingLastPathComponent()
        }
        return URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Resources/Renderer")
    }()
}

/// Serves `markview://app/…` from the renderer folder and `markview://local/<path>`
/// from disk. Local requests are limited to image files, so a document can show
/// its pictures but can't load anything else from the disk.
final class LocalSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "markview"

    private static let imageExtensions: Set<String> = [
        "png", "jpg", "jpeg", "gif", "svg", "webp", "bmp", "ico", "avif", "tif", "tiff", "heic", "apng",
    ]

    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url, let file = fileURL(for: url) else {
            urlSchemeTask.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        guard let data = try? Data(contentsOf: file) else {
            urlSchemeTask.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        let headers = [
            "Content-Type": Self.mimeType(for: file),
            "Content-Length": String(data.count),
            "Cache-Control": "no-store",
            "X-Content-Type-Options": "nosniff",
        ]
        let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)
            ?? URLResponse(url: url, mimeType: headers["Content-Type"], expectedContentLength: data.count, textEncodingName: nil)
        urlSchemeTask.didReceive(response)
        urlSchemeTask.didReceive(data)
        urlSchemeTask.didFinish()
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {}

    private func fileURL(for url: URL) -> URL? {
        switch url.host {
        case "app":
            let root = RendererResources.directory.standardizedFileURL
            let file = root.appendingPathComponent(url.path).standardizedFileURL
            guard file.path.hasPrefix(root.path + "/") else { return nil }
            return file
        case "local":
            let file = URL(fileURLWithPath: url.path).standardizedFileURL
            guard Self.imageExtensions.contains(file.pathExtension.lowercased()) else { return nil }
            var isDirectory: ObjCBool = false
            guard FileManager.default.fileExists(atPath: file.path, isDirectory: &isDirectory),
                  !isDirectory.boolValue else { return nil }
            return file
        default:
            return nil
        }
    }

    private static func mimeType(for file: URL) -> String {
        switch file.pathExtension.lowercased() {
        case "html": return "text/html; charset=utf-8"
        case "js": return "text/javascript; charset=utf-8"
        case "css": return "text/css; charset=utf-8"
        case "svg": return "image/svg+xml"
        default:
            return UTType(filenameExtension: file.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
        }
    }
}

/// Owns the reader's web view: loads the renderer once, sends documents to it
/// and receives its messages (outline, clicked links, copy requests).
@MainActor
final class ReaderController: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
    struct RenderRequest {
        var markdown: String
        var baseDir: String
        var rootDir: String
        var anchor: String?
        var preserveScroll: Bool
    }

    let webView: WKWebView
    weak var model: AppModel?

    private var isReady = false
    private var pending: RenderRequest?
    private var lastRequest: RenderRequest?

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.setURLSchemeHandler(LocalSchemeHandler(), forURLScheme: LocalSchemeHandler.scheme)
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        configuration.preferences.isElementFullscreenEnabled = false
        configuration.websiteDataStore = .nonPersistent()
        configuration.suppressesIncrementalRendering = true

        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()

        configuration.userContentController.add(WeakScriptMessageHandler(self), name: "markview")
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = false
        webView.allowsMagnification = true
        webView.setValue(false, forKey: "drawsBackground")
        #if DEBUG
        webView.isInspectable = true
        #endif
        loadRenderer()
    }

    private func loadRenderer() {
        isReady = false
        if let url = URL(string: "\(LocalSchemeHandler.scheme)://app/index.html") {
            webView.load(URLRequest(url: url))
        }
    }

    // MARK: Commands

    func render(_ request: RenderRequest) {
        lastRequest = request
        guard isReady else {
            pending = request
            return
        }
        let payload: [String: Any] = [
            "markdown": request.markdown,
            "baseDir": request.baseDir,
            "rootDir": request.rootDir,
            "anchor": request.anchor ?? NSNull(),
            "preserveScroll": request.preserveScroll,
        ]
        webView.callAsyncJavaScript(
            "return MarkviewRenderer.render(payload);",
            arguments: ["payload": payload],
            in: nil,
            in: .page
        ) { result in
            if case .failure(let error) = result {
                NSLog("Markview: render failed: \(error.localizedDescription)")
            }
        }
    }

    func scroll(to anchor: String) {
        guard isReady else { return }
        webView.callAsyncJavaScript(
            "return MarkviewRenderer.scrollToAnchor(anchor);",
            arguments: ["anchor": anchor],
            in: nil,
            in: .page,
            completionHandler: nil
        )
    }

    func find(_ text: String, backwards: Bool, completion: @escaping (Bool) -> Void) {
        guard !text.isEmpty else {
            completion(true)
            return
        }
        let configuration = WKFindConfiguration()
        configuration.backwards = backwards
        configuration.caseSensitive = false
        configuration.wraps = true
        webView.find(text, configuration: configuration) { result in
            completion(result.matchFound)
        }
    }

    // MARK: WKScriptMessageHandler

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
        switch type {
        case "ready":
            isReady = true
            if let request = pending ?? lastRequest {
                pending = nil
                render(request)
            }
        case "outline":
            let items = (body["items"] as? [[String: Any]] ?? []).compactMap { item -> OutlineItem? in
                guard let id = item["id"] as? String, let title = item["title"] as? String else { return nil }
                let level = (item["level"] as? NSNumber)?.intValue ?? 1
                return OutlineItem(id: id, level: level, title: title)
            }
            model?.outline = items
        case "activeHeading":
            model?.activeHeadingID = body["id"] as? String
        case "link":
            if let href = body["href"] as? String { model?.followLink(href) }
        case "external":
            if let string = body["url"] as? String, let url = URL(string: string),
               let scheme = url.scheme?.lowercased(), ["http", "https", "mailto", "tel"].contains(scheme) {
                NSWorkspace.shared.open(url)
            }
        case "copy":
            if let text = body["text"] as? String {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
            }
        default:
            break
        }
    }

    // MARK: WKNavigationDelegate

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void
    ) {
        let url = navigationAction.request.url
        let isRenderer = url?.scheme == LocalSchemeHandler.scheme && url?.host == "app" && url?.path == "/index.html"
        if isRenderer && navigationAction.navigationType != .linkActivated {
            decisionHandler(.allow)
            return
        }
        // The page never navigates away; links are handled by the renderer script.
        if navigationAction.navigationType == .linkActivated, let url,
           let scheme = url.scheme?.lowercased(), ["http", "https", "mailto"].contains(scheme) {
            NSWorkspace.shared.open(url)
        }
        decisionHandler(.cancel)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        loadRenderer()
    }
}

/// Breaks the retain cycle between WKUserContentController and its handler.
private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: (any WKScriptMessageHandler)?

    init(_ target: any WKScriptMessageHandler) {
        self.target = target
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(userContentController, didReceive: message)
    }
}

/// Puts the controller's web view in the SwiftUI hierarchy.
struct ReaderWebView: NSViewRepresentable {
    let controller: ReaderController

    func makeNSView(context: Context) -> WKWebView { controller.webView }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}
