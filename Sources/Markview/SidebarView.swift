import SwiftUI

struct SidebarView: View {
    @Bindable var model: AppModel

    var body: some View {
        Group {
            if model.rootURL == nil {
                ContentUnavailableView {
                    Label("No Folder", systemImage: "folder")
                } description: {
                    Text("Open a folder to see its Markdown files.")
                }
            } else if model.isScanning && model.files.isEmpty {
                ProgressView("Looking for Markdown files…")
                    .controlSize(.small)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if model.files.isEmpty {
                ContentUnavailableView {
                    Label("No Markdown Files", systemImage: "doc.text.magnifyingglass")
                } description: {
                    Text("This folder has no .md, .markdown or .mdx files.")
                }
            } else if !model.searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                SearchResultsList(model: model)
            } else {
                FileTreeList(model: model)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if model.rootURL != nil {
                SidebarFooter(model: model)
            }
        }
    }
}

private struct FileTreeList: View {
    @Bindable var model: AppModel

    var body: some View {
        List(selection: $model.sidebarSelection) {
            Section {
                ForEach(model.tree) { node in
                    FileNodeRow(node: node, model: model)
                }
            } header: {
                Text(model.rootURL?.lastPathComponent ?? "")
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(model.rootURL?.path ?? "")
            }
        }
        .listStyle(.sidebar)
    }
}

private struct FileNodeRow: View {
    let node: FileNode
    @Bindable var model: AppModel

    var body: some View {
        if let children = node.children {
            DisclosureGroup(isExpanded: expansion) {
                ForEach(children) { child in
                    FileNodeRow(node: child, model: model)
                }
            } label: {
                Label(node.name, systemImage: "folder")
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .tag(node.url)
            .contextMenu { FileContextMenu(url: node.url, model: model, isFolder: true) }
        } else {
            Label {
                Text(node.name)
                    .lineLimit(1)
                    .truncationMode(.middle)
            } icon: {
                Image(systemName: node.isReadme ? "book.closed" : "doc.text")
            }
            .tag(node.url)
            .contextMenu { FileContextMenu(url: node.url, model: model, isFolder: false) }
        }
    }

    private var expansion: Binding<Bool> {
        Binding(
            get: { model.expandedFolders.contains(node.url) },
            set: { expanded in
                if expanded {
                    model.expandedFolders.insert(node.url)
                } else {
                    model.expandedFolders.remove(node.url)
                }
            }
        )
    }
}

private struct SearchResultsList: View {
    @Bindable var model: AppModel

    var body: some View {
        let results = model.searchResults
        if results.isEmpty {
            ContentUnavailableView {
                Label("No Matches", systemImage: "magnifyingglass")
            } description: {
                Text(model.searchContents
                     ? "No file names or contents match “\(model.searchText)”."
                     : "No file names match “\(model.searchText)”.")
            }
        } else {
            List(selection: $model.sidebarSelection) {
                ForEach(results) { file in
                    VStack(alignment: .leading, spacing: 1) {
                        Label(file.name, systemImage: FileScanner.isReadme(file.name) ? "book.closed" : "doc.text")
                            .lineLimit(1)
                            .truncationMode(.middle)
                        if !file.folderPath.isEmpty {
                            Text(file.folderPath)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.head)
                                .padding(.leading, 22)
                        }
                    }
                    .padding(.vertical, 1)
                    .tag(file.url)
                    .contextMenu { FileContextMenu(url: file.url, model: model, isFolder: false) }
                }
            }
            .listStyle(.sidebar)
        }
    }
}

private struct SidebarFooter: View {
    @Bindable var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 8) {
                if model.isScanning || model.isSearchingContents {
                    ProgressView().controlSize(.mini)
                }
                Text(countText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Toggle("Contents", isOn: $model.searchContents)
                    .toggleStyle(.checkbox)
                    .controlSize(.small)
                    .font(.caption)
                    .help("Also match the text inside files when filtering")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
        }
        .background(.bar)
    }

    private var countText: String {
        let total = model.files.count
        let noun = total == 1 ? "file" : "files"
        let suffix = model.scanTruncated ? "+" : ""
        if model.searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            return "\(total)\(suffix) Markdown \(noun)"
        }
        return "\(model.searchResults.count) of \(total)\(suffix) \(noun)"
    }
}

struct FileContextMenu: View {
    let url: URL
    let model: AppModel
    let isFolder: Bool

    var body: some View {
        Button("Reveal in Finder") { model.revealInFinder(url) }
        if !isFolder {
            Button("Open in Default Editor") { model.openInEditor(url) }
        }
        Button("Copy Path") { model.copyPath(url) }
    }
}
