import AppKit
import Observation
import SwiftUI

struct OutlineItem: Identifiable, Hashable {
    let id: String
    let level: Int
    let title: String
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var appearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
}

enum DocumentState: Equatable {
    case none
    case loaded
    case missing(URL)
    case failed(String)
}

@MainActor
@Observable
final class AppModel {
    static let shared = AppModel()

    // MARK: Folder

    private(set) var rootURL: URL?
    private(set) var tree: [FileNode] = []
    private(set) var files: [MarkdownFile] = []
    private(set) var isScanning = false
    private(set) var scanTruncated = false
    var expandedFolders: Set<URL> = []

    // MARK: Document

    /// What's highlighted in the sidebar (a file or a folder).
    var sidebarSelection: URL? {
        didSet {
            guard sidebarSelection != oldValue, let url = sidebarSelection,
                  FileScanner.isMarkdown(url), url != currentFile else { return }
            loadDocument(url, anchor: pendingAnchor)
            pendingAnchor = nil
        }
    }

    private(set) var currentFile: URL?
    private(set) var documentState: DocumentState = .none
    private(set) var history: [URL] = []
    private(set) var historyIndex = -1

    // MARK: Search

    var searchText = "" {
        didSet { if searchText != oldValue { scheduleContentSearch() } }
    }

    var searchContents: Bool = UserDefaults.standard.bool(forKey: Keys.searchContents) {
        didSet {
            UserDefaults.standard.set(searchContents, forKey: Keys.searchContents)
            scheduleContentSearch()
        }
    }

    private(set) var contentMatches: Set<URL> = []
    private(set) var isSearchingContents = false

    // MARK: Reader

    var outline: [OutlineItem] = []
    var activeHeadingID: String?

    var showOutline: Bool = UserDefaults.standard.object(forKey: Keys.showOutline) as? Bool ?? true {
        didSet { UserDefaults.standard.set(showOutline, forKey: Keys.showOutline) }
    }

    var isFindVisible = false
    var findText = ""
    var findNotFound = false
    /// Bumped to move keyboard focus to the find field.
    var findFocusRequest = 0

    /// A short message shown over the reader, such as a broken link.
    private(set) var notice: String?

    var appearance: AppearanceMode = AppearanceMode(rawValue: UserDefaults.standard.string(forKey: Keys.appearance) ?? "") ?? .system {
        didSet {
            UserDefaults.standard.set(appearance.rawValue, forKey: Keys.appearance)
            applyAppearance()
        }
    }

    var zoom: Double = {
        let saved = UserDefaults.standard.double(forKey: Keys.zoom)
        return saved > 0 ? saved : 1
    }() {
        didSet {
            UserDefaults.standard.set(zoom, forKey: Keys.zoom)
            reader.webView.pageZoom = zoom
        }
    }

    private(set) var recentFolders: [URL] = []

    @ObservationIgnored let reader = ReaderController()
    @ObservationIgnored private var watcher: FolderWatcher?
    @ObservationIgnored private var pendingAnchor: String?
    @ObservationIgnored private var scanGeneration = 0
    @ObservationIgnored private var rescanTask: Task<Void, Never>?
    @ObservationIgnored private var reloadTask: Task<Void, Never>?
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    @ObservationIgnored private var noticeTask: Task<Void, Never>?
    @ObservationIgnored private var hasOpenedSomething = false

    private enum Keys {
        static let lastFolder = "lastFolder"
        static let recentFolders = "recentFolders"
        static let lastFiles = "lastFileByFolder"
        static let searchContents = "searchContents"
        static let showOutline = "showOutline"
        static let appearance = "appearance"
        static let zoom = "zoom"
    }

    private init() {
        recentFolders = (UserDefaults.standard.stringArray(forKey: Keys.recentFolders) ?? [])
            .map { URL(fileURLWithPath: $0) }
        reader.model = self
        reader.webView.pageZoom = zoom
    }

    // MARK: Launch

    func launch() {
        applyAppearance()
        if hasOpenedSomething { return }

        if let path = UserDefaults.standard.string(forKey: Keys.lastFolder) {
            var isDirectory: ObjCBool = false
            if FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory), isDirectory.boolValue {
                openFolder(URL(fileURLWithPath: path))
            }
        }
    }

    // MARK: Opening

    /// Opens a folder, or a Markdown file (in its folder, unless it's inside the open one).
    func open(_ url: URL) {
        hasOpenedSomething = true
        let url = FileScanner.canonical(url)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            NSSound.beep()
            return
        }
        if isDirectory.boolValue {
            openFolder(url)
        } else if FileScanner.isMarkdown(url) {
            if let rootURL, url.path.hasPrefix(rootURL.path + "/") {
                openFile(url)
            } else if rootURL == nil, let last = UserDefaults.standard.string(forKey: Keys.lastFolder),
                      url.path.hasPrefix(last + "/") {
                // At launch, a file inside the folder used last time opens in that folder.
                openFolder(URL(fileURLWithPath: last), selecting: url)
            } else {
                openFolder(url.deletingLastPathComponent(), selecting: url)
            }
        } else {
            NSSound.beep()
        }
    }

    func showOpenPanel() {
        let panel = NSOpenPanel()
        panel.title = "Open Folder"
        panel.message = "Choose a folder to browse its Markdown files."
        panel.prompt = "Open"
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowedContentTypes = FileScanner.markdownExtensions.compactMap { .init(filenameExtension: $0) } + [.folder]
        panel.allowsMultipleSelection = false
        if let rootURL { panel.directoryURL = rootURL.deletingLastPathComponent() }
        if panel.runModal() == .OK, let url = panel.url {
            open(url)
        }
    }

    func openFolder(_ folder: URL, selecting file: URL? = nil) {
        hasOpenedSomething = true
        let folder = FileScanner.canonical(folder)
        let isNewFolder = folder != rootURL

        rootURL = folder
        if isNewFolder {
            tree = []
            files = []
            expandedFolders = []
            contentMatches = []
            searchText = ""
            closeDocument()
            history = []
            historyIndex = -1
        }
        addRecent(folder)
        UserDefaults.standard.set(folder.path, forKey: Keys.lastFolder)
        NSDocumentController.shared.noteNewRecentDocumentURL(folder)

        watcher = FolderWatcher(url: folder) { [weak self] events in
            MainActor.assumeIsolated { self?.handle(events) }
        }
        scan(selecting: file, isFirstScan: isNewFolder)
    }

    func closeFolder() {
        watcher = nil
        rootURL = nil
        tree = []
        files = []
        expandedFolders = []
        searchText = ""
        closeDocument()
        history = []
        historyIndex = -1
        UserDefaults.standard.removeObject(forKey: Keys.lastFolder)
    }

    // MARK: Scanning

    private func scan(selecting file: URL? = nil, isFirstScan: Bool) {
        guard let root = rootURL else { return }
        scanGeneration += 1
        let generation = scanGeneration
        isScanning = true

        Task {
            let result = await Task.detached(priority: .userInitiated) { FileScanner.scan(root) }.value
            guard generation == self.scanGeneration, root == self.rootURL else { return }
            self.isScanning = false
            self.tree = result.tree
            self.files = result.files
            self.scanTruncated = result.truncated

            if isFirstScan {
                if result.files.count <= 60 {
                    self.expandedFolders = Set(Self.folderURLs(in: result.tree))
                }
                if let target = file ?? self.rememberedFile(in: root) ?? Self.defaultFile(in: result.tree) {
                    self.openFile(target)
                }
            } else if let current = self.currentFile, !FileManager.default.fileExists(atPath: current.path) {
                self.documentState = .missing(current)
                self.outline = []
            }
            if !self.searchText.isEmpty { self.scheduleContentSearch() }
        }
    }

    private static func folderURLs(in nodes: [FileNode]) -> [URL] {
        nodes.flatMap { node -> [URL] in
            guard let children = node.children else { return [] }
            return [node.url] + folderURLs(in: children)
        }
    }

    /// The root README, else the first file at the top of the tree.
    private static func defaultFile(in nodes: [FileNode]) -> URL? {
        if let readme = nodes.first(where: { !$0.isFolder && $0.isReadme }) { return readme.url }
        if let file = nodes.first(where: { !$0.isFolder }) { return file.url }
        for node in nodes {
            if let children = node.children, let file = defaultFile(in: children) { return file }
        }
        return nil
    }

    private func handle(_ events: [FolderWatcher.Event]) {
        let relevant = events.filter { event in
            !event.path.contains("/node_modules/") && !event.path.contains("/.git/")
        }
        guard !relevant.isEmpty else { return }

        if let current = currentFile?.path, relevant.contains(where: { $0.path == current }) {
            reloadTask?.cancel()
            reloadTask = Task {
                try? await Task.sleep(for: .milliseconds(120))
                guard !Task.isCancelled else { return }
                self.reloadCurrentFile(preserveScroll: true)
            }
        }

        let structural = relevant.contains(where: \.affectsTree)
        let contentChanged = relevant.contains { FileScanner.isMarkdown(URL(fileURLWithPath: $0.path)) }

        if structural {
            rescanTask?.cancel()
            rescanTask = Task {
                try? await Task.sleep(for: .milliseconds(400))
                guard !Task.isCancelled else { return }
                self.scan(isFirstScan: false)
            }
        } else if contentChanged && searchContents && !searchText.isEmpty {
            scheduleContentSearch()
        }
    }

    func rescan() {
        guard rootURL != nil else { return }
        scan(isFirstScan: false)
        reloadCurrentFile(preserveScroll: true)
    }

    // MARK: Documents

    func openFile(_ url: URL, anchor: String? = nil) {
        if url == currentFile {
            if let anchor { reader.scroll(to: anchor) }
            sidebarSelection = url
            return
        }
        revealInSidebar(url)
        if files.contains(where: { $0.url == url }) {
            pendingAnchor = anchor
            sidebarSelection = url
            if currentFile != url {
                // The selection didn't change (already selected), load directly.
                loadDocument(url, anchor: anchor)
                pendingAnchor = nil
            }
        } else {
            loadDocument(url, anchor: anchor)
        }
    }

    private func loadDocument(_ url: URL, anchor: String? = nil, recordHistory: Bool = true) {
        currentFile = url
        isFindVisible = false
        findNotFound = false
        if recordHistory {
            if historyIndex < history.count - 1 {
                history.removeSubrange((historyIndex + 1)...)
            }
            if history.last != url {
                history.append(url)
                if history.count > 100 { history.removeFirst() }
            }
            historyIndex = history.count - 1
        }
        if let rootURL, url.path.hasPrefix(rootURL.path + "/") {
            var remembered = UserDefaults.standard.dictionary(forKey: Keys.lastFiles) as? [String: String] ?? [:]
            remembered[rootURL.path] = url.path
            if remembered.count > 50 { remembered.removeValue(forKey: remembered.keys.first!) }
            UserDefaults.standard.set(remembered, forKey: Keys.lastFiles)
        }
        render(url, anchor: anchor, preserveScroll: false)
    }

    private func render(_ url: URL, anchor: String?, preserveScroll: Bool) {
        guard FileManager.default.fileExists(atPath: url.path) else {
            documentState = .missing(url)
            outline = []
            return
        }
        do {
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            guard size <= 20_000_000 else {
                documentState = .failed("This file is too large to preview (\(ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file))).")
                outline = []
                return
            }
            let text = try FileScanner.readText(url)
            reader.render(.init(
                markdown: text,
                baseDir: url.deletingLastPathComponent().path,
                rootDir: rootURL?.path ?? url.deletingLastPathComponent().path,
                anchor: anchor,
                preserveScroll: preserveScroll
            ))
            documentState = .loaded
        } catch {
            documentState = .failed(error.localizedDescription)
            outline = []
        }
    }

    func reloadCurrentFile(preserveScroll: Bool = true) {
        guard let currentFile else { return }
        render(currentFile, anchor: nil, preserveScroll: preserveScroll)
    }

    private func closeDocument() {
        currentFile = nil
        sidebarSelection = nil
        documentState = .none
        outline = []
        activeHeadingID = nil
        isFindVisible = false
    }

    private func rememberedFile(in root: URL) -> URL? {
        let remembered = UserDefaults.standard.dictionary(forKey: Keys.lastFiles) as? [String: String]
        guard let path = remembered?[root.path], FileManager.default.fileExists(atPath: path) else { return nil }
        return URL(fileURLWithPath: path)
    }

    func revealInSidebar(_ url: URL) {
        guard let rootURL else { return }
        var folder = url.deletingLastPathComponent()
        while folder.path.hasPrefix(rootURL.path + "/") {
            expandedFolders.insert(folder)
            folder = folder.deletingLastPathComponent()
        }
    }

    // MARK: History

    var canGoBack: Bool { historyIndex > 0 }
    var canGoForward: Bool { historyIndex >= 0 && historyIndex < history.count - 1 }

    func goBack() { moveInHistory(by: -1) }
    func goForward() { moveInHistory(by: 1) }

    private func moveInHistory(by offset: Int) {
        let index = historyIndex + offset
        guard history.indices.contains(index) else { return }
        historyIndex = index
        let url = history[index]
        revealInSidebar(url)
        loadDocument(url, recordHistory: false)
        if files.contains(where: { $0.url == url }) { sidebarSelection = url }
    }

    // MARK: Links

    /// Opens a relative link clicked in the reader.
    func followLink(_ href: String) {
        guard let currentFile else { return }
        var path = href
        var fragment: String?
        if let hash = path.firstIndex(of: "#") {
            fragment = String(path[path.index(after: hash)...])
            path = String(path[..<hash])
        }
        if let query = path.firstIndex(of: "?") {
            path = String(path[..<query])
        }
        let decoded = path.removingPercentEncoding ?? path
        if decoded.isEmpty {
            if let fragment { reader.scroll(to: fragment) }
            return
        }

        let target: URL
        if decoded.hasPrefix("/") {
            // GitHub treats "/docs/x.md" as relative to the repository root.
            let rooted = rootURL.map { $0.appendingPathComponent(String(decoded.dropFirst())) }
            if let rooted, FileManager.default.fileExists(atPath: rooted.path) {
                target = rooted
            } else {
                target = URL(fileURLWithPath: decoded)
            }
        } else if decoded.hasPrefix("~") {
            target = URL(fileURLWithPath: (decoded as NSString).expandingTildeInPath)
        } else {
            target = currentFile.deletingLastPathComponent().appendingPathComponent(decoded)
        }
        let url = target.standardizedFileURL

        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else {
            showNotice("Couldn't find \(decoded)")
            return
        }

        if isDirectory.boolValue {
            let readme = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil))?
                .filter { FileScanner.isMarkdown($0) && FileScanner.isReadme($0.lastPathComponent) }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
                .first
            if let readme {
                openFile(readme, anchor: fragment)
            } else {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        } else if FileScanner.isMarkdown(url) {
            openFile(url, anchor: fragment)
        } else {
            NSWorkspace.shared.open(url)
        }
    }

    func showNotice(_ text: String) {
        notice = text
        noticeTask?.cancel()
        noticeTask = Task {
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            self.notice = nil
        }
    }

    // MARK: Search

    /// Files matching the sidebar filter: names first, then content matches.
    var searchResults: [MarkdownFile] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return files }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        let byName = files.filter { $0.relativePath.range(of: query, options: options) != nil }
        guard searchContents else { return byName }
        let names = Set(byName.map(\.url))
        let byContent = files.filter { contentMatches.contains($0.url) && !names.contains($0.url) }
        return byName + byContent
    }

    private func scheduleContentSearch() {
        searchTask?.cancel()
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard searchContents, query.count >= 2 else {
            contentMatches = []
            isSearchingContents = false
            return
        }
        let urls = files.map(\.url)
        isSearchingContents = true
        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled else { return }
            let matches = await Task.detached(priority: .userInitiated) {
                FileScanner.filesContaining(query, in: urls)
            }.value
            guard !Task.isCancelled else { return }
            self.contentMatches = matches
            self.isSearchingContents = false
        }
    }

    // MARK: Find in page

    func showFind() {
        guard currentFile != nil else { return }
        isFindVisible = true
        findFocusRequest += 1
    }

    func hideFind() {
        isFindVisible = false
        findNotFound = false
    }

    func findNext(backwards: Bool = false) {
        guard !findText.isEmpty else {
            findNotFound = false
            return
        }
        if !isFindVisible { isFindVisible = true }
        reader.find(findText, backwards: backwards) { [weak self] found in
            self?.findNotFound = !found
        }
    }

    // MARK: File actions

    func revealInFinder() {
        guard let url = currentFile ?? rootURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func openInEditor(_ url: URL? = nil) {
        guard let url = url ?? currentFile else { return }
        let workspace = NSWorkspace.shared
        var application = workspace.urlForApplication(toOpen: url)
        if application == nil || application?.standardizedFileURL == Bundle.main.bundleURL.standardizedFileURL {
            application = workspace.urlForApplication(withBundleIdentifier: "com.apple.TextEdit")
        }
        if let application {
            workspace.open([url], withApplicationAt: application, configuration: NSWorkspace.OpenConfiguration())
        } else {
            workspace.open(url)
        }
    }

    func copyPath(_ url: URL? = nil) {
        guard let url = url ?? currentFile else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.path, forType: .string)
        showNotice("Copied path")
    }

    // MARK: Recent folders

    private func addRecent(_ folder: URL) {
        recentFolders.removeAll { $0 == folder }
        recentFolders.insert(folder, at: 0)
        if recentFolders.count > 10 { recentFolders.removeLast(recentFolders.count - 10) }
        UserDefaults.standard.set(recentFolders.map(\.path), forKey: Keys.recentFolders)
    }

    func clearRecentFolders() {
        recentFolders = []
        UserDefaults.standard.removeObject(forKey: Keys.recentFolders)
        NSDocumentController.shared.clearRecentDocuments(nil)
    }

    // MARK: Appearance

    func applyAppearance() {
        NSApp?.appearance = appearance.appearance
    }

    // MARK: Titles

    var windowTitle: String {
        currentFile?.lastPathComponent ?? rootURL?.lastPathComponent ?? "Markview"
    }

    var windowSubtitle: String {
        guard let rootURL else { return "" }
        guard let currentFile else { return rootURL.lastPathComponent }
        guard currentFile.path.hasPrefix(rootURL.path + "/") else {
            return currentFile.deletingLastPathComponent().path
        }
        let relative = String(currentFile.deletingLastPathComponent().path.dropFirst(rootURL.path.count))
        return rootURL.lastPathComponent + relative
    }
}
