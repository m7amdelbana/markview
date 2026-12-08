#if DEBUG
import AppKit
import WebKit

/// Debug-build-only hooks for scripted checks and README screenshots.
///
/// MARKVIEW_WINDOW_SIZE=1280x800   resize the window
/// MARKVIEW_SELECT=/path/file.md   open a file in the current folder
/// MARKVIEW_SEARCH=text            type into the sidebar filter
/// MARKVIEW_FIND=text              open the find bar with this text
/// MARKVIEW_EVAL_JS=script          run JavaScript in the reader and log the result
/// MARKVIEW_SNAPSHOT=/path.png     save the window as a PNG after MARKVIEW_SNAPSHOT_DELAY seconds
/// MARKVIEW_QUIT=1                 quit after the snapshot
@MainActor
enum DebugHooks {
    static func run(model: AppModel) {
        let env = ProcessInfo.processInfo.environment
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(900))
            let window = NSApp.windows.first { $0.canBecomeMain }
            log("windows: \(NSApp.windows.map { "\($0.className) \($0.frame) main:\($0.canBecomeMain)" })")
            if let size = env["MARKVIEW_WINDOW_SIZE"], let window {
                let parts = size.split(separator: "x").compactMap { Double($0) }
                if parts.count == 2 {
                    window.setContentSize(NSSize(width: parts[0], height: parts[1]))
                    window.center()
                }
            }
            if let path = env["MARKVIEW_SELECT"] {
                model.open(URL(fileURLWithPath: path))
            }
            if let text = env["MARKVIEW_SEARCH"] {
                model.searchText = text
            }
            if let text = env["MARKVIEW_FIND"] {
                model.showFind()
                model.findText = text
                try? await Task.sleep(for: .milliseconds(300))
                model.findNext()
            }
            if let script = env["MARKVIEW_EVAL_JS"] {
                try? await Task.sleep(for: .seconds(Double(env["MARKVIEW_EVAL_DELAY"] ?? "") ?? 2))
                do {
                    let result = try await model.reader.webView.callAsyncJavaScript(script, contentWorld: .page)
                    log("eval: \(String(describing: result))")
                } catch {
                    log("eval failed: \(error)")
                }
            }
            if env["MARKVIEW_MENUS"] == "1", let menu = NSApp.mainMenu {
                for item in menu.items {
                    let titles = item.submenu?.items.map { $0.isSeparatorItem ? "—" : "\($0.title)[\($0.keyEquivalentModifierMask.rawValue >> 17):\($0.keyEquivalent)]" } ?? []
                    log("menu \(item.title): \(titles.joined(separator: ", "))")
                }
            }
            guard let output = env["MARKVIEW_SNAPSHOT"] else {
                if env["MARKVIEW_QUIT"] == "1" {
                    try? await Task.sleep(for: .seconds(1))
                    NSApp.terminate(nil)
                }
                return
            }
            let delay = Double(env["MARKVIEW_SNAPSHOT_DELAY"] ?? "") ?? 2
            try? await Task.sleep(for: .seconds(delay))
            log("root=\(model.rootURL?.path ?? "nil") files=\(model.files.count) current=\(model.currentFile?.lastPathComponent ?? "nil")")
            if let window {
                await snapshot(window, model: model, to: URL(fileURLWithPath: output))
            }
            if env["MARKVIEW_QUIT"] == "1" { NSApp.terminate(nil) }
        }
    }

    static func log(_ message: String) {
        FileHandle.standardError.write(Data("Markview debug: \(message)\n".utf8))
    }

    private typealias WindowImageFunction = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?

    private static func snapshot(_ window: NSWindow, model: AppModel, to url: URL) async {
        // An app may always capture its own windows, so this needs no permission.
        if let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") {
            let capture = unsafeBitCast(symbol, to: WindowImageFunction.self)
            // kCGWindowListOptionIncludingWindow, kCGWindowImageBestResolution
            if let image = capture(.null, 1 << 3, UInt32(window.windowNumber), 1 << 3)?.takeRetainedValue() {
                write(image, to: url)
                return
            }
        }
        log("CGWindowListCreateImage unavailable or refused")
    }

    private static func write(_ image: CGImage, to url: URL) {
        let rep = NSBitmapImageRep(cgImage: image)
        guard let data = rep.representation(using: .png, properties: [:]) else { return }
        try? data.write(to: url)
        log("wrote snapshot \(url.path) \(image.width)x\(image.height)")
    }
}
#endif
