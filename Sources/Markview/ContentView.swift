import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @Bindable var model: AppModel
    @State private var isDropTargeted = false

    var body: some View {
        NavigationSplitView {
            SidebarView(model: model)
                .navigationSplitViewColumnWidth(min: 210, ideal: 270, max: 440)
        } detail: {
            DetailView(model: model)
        }
        .searchable(text: $model.searchText, placement: .sidebar, prompt: "Filter files")
        .navigationTitle(model.windowTitle)
        .navigationSubtitle(model.windowSubtitle)
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            guard let provider = providers.first else { return false }
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                guard let url else { return }
                DispatchQueue.main.async { model.open(url) }
            }
            return true
        }
        .overlay {
            if isDropTargeted {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Color.accentColor, lineWidth: 3)
                    .padding(4)
                    .allowsHitTesting(false)
            }
        }
        .frame(minWidth: 720, minHeight: 440)
    }
}

struct DetailView: View {
    @Bindable var model: AppModel

    var body: some View {
        ZStack {
            ReaderWebView(controller: model.reader)
                .opacity(model.documentState == .loaded ? 1 : 0)
            placeholder
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if model.isFindVisible {
                FindBar(model: model)
            }
        }
        .overlay(alignment: .bottom) {
            if let notice = model.notice {
                Text(notice)
                    .font(.callout)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.regularMaterial, in: Capsule())
                    .shadow(color: .black.opacity(0.12), radius: 6, y: 2)
                    .padding(.bottom, 18)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: model.notice)
        .inspector(isPresented: outlinePresented) {
            OutlineView(model: model)
                .inspectorColumnWidth(min: 180, ideal: 230, max: 360)
        }
        .toolbar { ReaderToolbar(model: model) }
    }

    /// The outline shows only while a file is open.
    private var outlinePresented: Binding<Bool> {
        Binding(
            get: { model.showOutline && model.currentFile != nil },
            set: { model.showOutline = $0 }
        )
    }

    @ViewBuilder
    private var placeholder: some View {
        switch model.documentState {
        case .loaded:
            EmptyView()
        case .none:
            if model.rootURL == nil {
                WelcomeView(model: model)
            } else if model.files.isEmpty {
                Color.clear
            } else {
                ContentUnavailableView {
                    Label("No File Selected", systemImage: "doc.text")
                } description: {
                    Text("Choose a Markdown file in the sidebar.")
                }
            }
        case .missing(let url):
            ContentUnavailableView {
                Label("File Not Found", systemImage: "questionmark.folder")
            } description: {
                Text("“\(url.lastPathComponent)” was moved or deleted.")
            }
        case .failed(let message):
            ContentUnavailableView {
                Label("Can't Show This File", systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            }
        }
    }
}

private struct ReaderToolbar: ToolbarContent {
    @Bindable var model: AppModel

    var body: some ToolbarContent {
        ToolbarItemGroup(placement: .navigation) {
            ControlGroup {
                Button { model.goBack() } label: {
                    Label("Back", systemImage: "chevron.backward")
                }
                .disabled(!model.canGoBack)
                .help("Back")
                Button { model.goForward() } label: {
                    Label("Forward", systemImage: "chevron.forward")
                }
                .disabled(!model.canGoForward)
                .help("Forward")
            }
            .controlGroupStyle(.navigation)
        }
        ToolbarItemGroup(placement: .primaryAction) {
            Button { model.revealInFinder() } label: {
                Label("Reveal in Finder", systemImage: "folder")
            }
            .help("Reveal in Finder")
            .disabled(model.rootURL == nil)

            Button { model.openInEditor() } label: {
                Label("Open in Editor", systemImage: "square.and.pencil")
            }
            .help("Open in Default Editor")
            .disabled(model.currentFile == nil)

            Button { model.copyPath() } label: {
                Label("Copy Path", systemImage: "doc.on.doc")
            }
            .help("Copy Path")
            .disabled(model.currentFile == nil)

            Button { model.showOutline.toggle() } label: {
                Label("Outline", systemImage: "list.bullet.indent")
            }
            .help(model.showOutline ? "Hide Outline" : "Show Outline")
        }
    }
}

struct WelcomeView: View {
    let model: AppModel

    var body: some View {
        VStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 96, height: 96)
            Text("Markview")
                .font(.system(size: 26, weight: .semibold))
            Text("Open a folder to browse its Markdown files")
                .font(.title3)
                .foregroundStyle(.secondary)
            Button {
                model.showOpenPanel()
            } label: {
                Text("Open Folder…").padding(.horizontal, 8)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.top, 6)
            Text("or drop a folder onto this window")
                .font(.callout)
                .foregroundStyle(.tertiary)

            let recents = model.recentFolders.filter { FileManager.default.fileExists(atPath: $0.path) }.prefix(5)
            if !recents.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Recent")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    ForEach(Array(recents), id: \.self) { folder in
                        Button {
                            model.openFolder(folder)
                        } label: {
                            Label {
                                Text(folder.lastPathComponent)
                                Text(abbreviated(folder.deletingLastPathComponent().path))
                                    .foregroundStyle(.secondary)
                            } icon: {
                                Image(systemName: "folder")
                            }
                            .lineLimit(1)
                            .truncationMode(.middle)
                        }
                        .buttonStyle(.plain)
                        .help(folder.path)
                    }
                }
                .frame(maxWidth: 380, alignment: .leading)
                .padding(.top, 22)
            }
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func abbreviated(_ path: String) -> String {
        (path as NSString).abbreviatingWithTildeInPath
    }
}

struct OutlineView: View {
    @Bindable var model: AppModel

    var body: some View {
        Group {
            if model.outline.isEmpty {
                ContentUnavailableView {
                    Label("No Headings", systemImage: "list.bullet.indent")
                } description: {
                    Text(model.currentFile == nil ? "Open a file to see its outline." : "This file has no headings.")
                }
            } else {
                let minLevel = model.outline.map(\.level).min() ?? 1
                List(selection: activeHeading) {
                    Section("Outline") {
                        ForEach(model.outline) { item in
                            Text(item.title)
                                .font(item.level == minLevel ? .body.weight(.medium) : .body)
                                .foregroundStyle(item.level > minLevel + 1 ? .secondary : .primary)
                                .lineLimit(2)
                                .padding(.leading, CGFloat(min(item.level - minLevel, 4)) * 12)
                                .tag(item.id)
                        }
                    }
                }
                .listStyle(.sidebar)
            }
        }
    }

    private var activeHeading: Binding<String?> {
        Binding(
            get: { model.activeHeadingID },
            set: { id in
                guard let id else { return }
                model.activeHeadingID = id
                model.reader.scroll(to: id)
            }
        )
    }
}

struct FindBar: View {
    @Bindable var model: AppModel
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Find in page", text: $model.findText)
                        .textFieldStyle(.plain)
                        .focused($focused)
                        .onSubmit { model.findNext() }
                        .onChange(of: model.findText) { model.findNext() }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.background, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(.separator))
                .frame(maxWidth: 320)

                if model.findNotFound {
                    Text("Not found")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                ControlGroup {
                    Button { model.findNext(backwards: true) } label: {
                        Image(systemName: "chevron.up")
                    }
                    .help("Previous Match (⇧⌘G)")
                    Button { model.findNext() } label: {
                        Image(systemName: "chevron.down")
                    }
                    .help("Next Match (⌘G)")
                }
                .frame(width: 64)
                .disabled(model.findText.isEmpty)
                Button("Done") { model.hideFind() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            Divider()
        }
        .background(.bar)
        .onAppear { focused = true }
        .onChange(of: model.findFocusRequest) { focused = true }
    }
}
