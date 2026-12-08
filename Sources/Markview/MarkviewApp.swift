import AppKit
import SwiftUI

@main
struct MarkviewApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model = AppModel.shared

    var body: some Scene {
        Window("Markview", id: "main") {
            ContentView(model: model)
        }
        .defaultSize(width: 1180, height: 760)
        .commands {
            SidebarCommands()
            MarkviewCommands(model: model)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var didFinishLaunching = false
    private var launchURL: URL?

    func applicationDidFinishLaunching(_ notification: Notification) {
        didFinishLaunching = true
        AppModel.shared.applyAppearance()
        if let url = launchURL ?? Self.pathArgument() {
            AppModel.shared.open(url)
        } else {
            AppModel.shared.launch()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { MainWindow.showIfNeeded() }
        #if DEBUG
        DebugHooks.run(model: AppModel.shared)
        #endif
    }

    /// A folder or file given on the command line: `Markview.app/Contents/MacOS/Markview ~/notes`.
    private static func pathArgument() -> URL? {
        var skipNext = false
        for argument in CommandLine.arguments.dropFirst() {
            if skipNext { skipNext = false; continue }
            if argument.hasPrefix("-") { skipNext = !argument.hasPrefix("--"); continue }
            let url = URL(fileURLWithPath: (argument as NSString).expandingTildeInPath)
            if FileManager.default.fileExists(atPath: url.path) { return url }
        }
        return nil
    }

    /// Folders or Markdown files dropped on the Dock icon or opened with "Open With".
    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first else { return }
        // Files opened at launch arrive before the window exists; open them once it does.
        guard didFinishLaunching else {
            launchURL = url
            return
        }
        AppModel.shared.open(url)
        MainWindow.showIfNeeded()
        NSApp.windows.first { $0.canBecomeMain }?.makeKeyAndOrderFront(nil)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

/// Lets AppKit code open the main window (SwiftUI skips it when the app is
/// launched with a path on the command line).
@MainActor
enum MainWindow {
    static var open: OpenWindowAction?

    static func showIfNeeded() {
        let hasWindow = NSApp.windows.contains { $0.canBecomeMain && $0.isVisible }
        if !hasWindow { open?(id: "main") }
    }
}

struct MarkviewCommands: Commands {
    @Bindable var model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        let _ = (MainWindow.open = openWindow)
        CommandGroup(replacing: .newItem) {
            Button("Open Folder…") { model.showOpenPanel() }
                .keyboardShortcut("o")

            Menu("Open Recent") {
                ForEach(model.recentFolders, id: \.self) { folder in
                    Button(folder.lastPathComponent) { model.openFolder(folder) }
                }
                if !model.recentFolders.isEmpty { Divider() }
                Button("Clear Menu") { model.clearRecentFolders() }
                    .disabled(model.recentFolders.isEmpty)
            }

            Divider()

            Button("Reveal in Finder") { model.revealInFinder() }
                .keyboardShortcut("r", modifiers: [.command, .shift])
                .disabled(model.rootURL == nil)
            Button("Open in Default Editor") { model.openInEditor() }
                .keyboardShortcut("e")
                .disabled(model.currentFile == nil)
            Button("Copy Path") { model.copyPath() }
                .keyboardShortcut("c", modifiers: [.command, .option])
                .disabled(model.currentFile == nil)

            Divider()

            Button("Close Folder") { model.closeFolder() }
                .disabled(model.rootURL == nil)
        }

        CommandGroup(replacing: .textEditing) {
            Button("Find…") { model.showFind() }
                .keyboardShortcut("f")
                .disabled(model.currentFile == nil)
            Button("Find Next") { model.findNext() }
                .keyboardShortcut("g")
                .disabled(model.findText.isEmpty)
            Button("Find Previous") { model.findNext(backwards: true) }
                .keyboardShortcut("g", modifiers: [.command, .shift])
                .disabled(model.findText.isEmpty)
        }

        CommandGroup(after: .sidebar) {
            Button(model.showOutline ? "Hide Outline" : "Show Outline") { model.showOutline.toggle() }
                .keyboardShortcut("0", modifiers: [.command, .option])
            Button("Reload") { model.rescan() }
                .keyboardShortcut("r")
                .disabled(model.rootURL == nil)

            Divider()

            Button("Actual Size") { model.zoom = 1 }
                .keyboardShortcut("0")
            Button("Zoom In") { model.zoom = min(model.zoom + 0.1, 3) }
                .keyboardShortcut("=")
            Button("Zoom Out") { model.zoom = max(model.zoom - 0.1, 0.5) }
                .keyboardShortcut("-")

            Divider()

            Picker("Appearance", selection: $model.appearance) {
                ForEach(AppearanceMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }

            Divider()
        }

        CommandGroup(after: .toolbar) {
            Button("Back") { model.goBack() }
                .keyboardShortcut("[")
                .disabled(!model.canGoBack)
            Button("Forward") { model.goForward() }
                .keyboardShortcut("]")
                .disabled(!model.canGoForward)
        }

        CommandGroup(replacing: .help) {
            Button("Markview on GitHub") {
                if let url = URL(string: "https://github.com/m7amdelbana/markview") {
                    NSWorkspace.shared.open(url)
                }
            }
        }
    }
}
