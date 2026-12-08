import Foundation

/// A folder or Markdown file in the sidebar tree.
struct FileNode: Identifiable, Hashable, Sendable {
    let url: URL
    let name: String
    /// `nil` for files, the folder's contents for folders.
    var children: [FileNode]?

    var id: URL { url }
    var isFolder: Bool { children != nil }
    var isReadme: Bool { FileScanner.isReadme(name) }
}

/// A Markdown file with its path inside the opened folder, used for search.
struct MarkdownFile: Identifiable, Hashable, Sendable {
    let url: URL
    let relativePath: String

    var id: URL { url }
    var name: String { url.lastPathComponent }
    var folderPath: String {
        let folder = (relativePath as NSString).deletingLastPathComponent
        return folder
    }
}

enum FileScanner {
    static let markdownExtensions: Set<String> = ["md", "markdown", "mdx", "mdown", "mkd", "mkdn"]

    /// Folders that hold dependencies or build output rather than documentation.
    /// Hidden folders (.git, .build, .venv, …) are skipped as well.
    static let skippedFolders: Set<String> = [
        "node_modules", "build", "dist", "DerivedData", "Pods", "__pycache__", "venv",
    ]

    static let maxFiles = 20_000
    static let maxDepth = 40

    struct Result: Sendable {
        var tree: [FileNode]
        var files: [MarkdownFile]
        var truncated: Bool
    }

    /// The real path, with symbolic links resolved (`/tmp` becomes `/private/tmp`,
    /// matching the paths FSEvents reports).
    static func canonical(_ url: URL) -> URL {
        guard let resolved = realpath(url.path, nil) else { return url.standardizedFileURL }
        defer { free(resolved) }
        return URL(fileURLWithPath: String(cString: resolved))
    }

    static func isMarkdown(_ url: URL) -> Bool {
        markdownExtensions.contains(url.pathExtension.lowercased())
    }

    static func isReadme(_ name: String) -> Bool {
        let base = (name as NSString).deletingPathExtension.lowercased()
        return base == "readme"
    }

    static func shouldSkipFolder(named name: String) -> Bool {
        name.hasPrefix(".") || skippedFolders.contains(name)
    }

    /// Walks `root` and returns every Markdown file below it as a tree.
    /// Folders without Markdown files are left out. Symbolic links to folders
    /// are not followed, so loops can't happen.
    static func scan(_ root: URL) -> Result {
        var files: [MarkdownFile] = []
        var truncated = false
        let rootPath = root.path

        func walk(_ folder: URL, depth: Int) -> [FileNode] {
            guard depth <= maxDepth, !truncated else { return [] }
            let keys: [URLResourceKey] = [.isDirectoryKey, .isSymbolicLinkKey, .isPackageKey, .isRegularFileKey]
            guard let entries = try? FileManager.default.contentsOfDirectory(
                at: folder,
                includingPropertiesForKeys: keys,
                options: [.skipsHiddenFiles]
            ) else { return [] }

            var readmes: [FileNode] = []
            var documents: [FileNode] = []
            var folders: [FileNode] = []

            for entry in entries {
                let values = try? entry.resourceValues(forKeys: Set(keys))
                let name = entry.lastPathComponent
                let isSymlink = values?.isSymbolicLink ?? false
                let isDirectory = values?.isDirectory ?? false

                if isDirectory && !isSymlink {
                    if values?.isPackage == true || shouldSkipFolder(named: name) { continue }
                    let children = walk(entry, depth: depth + 1)
                    if !children.isEmpty {
                        folders.append(FileNode(url: entry, name: name, children: children))
                    }
                    continue
                }

                guard isMarkdown(entry) else { continue }
                if isSymlink {
                    // A link to a Markdown file is fine; a link to a folder is not followed.
                    var isDir: ObjCBool = false
                    guard FileManager.default.fileExists(atPath: entry.path, isDirectory: &isDir), !isDir.boolValue else { continue }
                }
                if files.count >= maxFiles {
                    truncated = true
                    break
                }
                let node = FileNode(url: entry, name: name, children: nil)
                if isReadme(name) { readmes.append(node) } else { documents.append(node) }
                let relative = String(entry.path.dropFirst(rootPath.count).drop(while: { $0 == "/" }))
                files.append(MarkdownFile(url: entry, relativePath: relative))
            }

            let byName: (FileNode, FileNode) -> Bool = {
                $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
            return readmes.sorted(by: byName) + documents.sorted(by: byName) + folders.sorted(by: byName)
        }

        let tree = walk(root, depth: 0)
        let sortedFiles = files.sorted {
            $0.relativePath.localizedStandardCompare($1.relativePath) == .orderedAscending
        }
        return Result(tree: tree, files: sortedFiles, truncated: truncated)
    }

    /// The files whose text contains `query` (case and diacritics ignored).
    static func filesContaining(_ query: String, in files: [URL]) -> Set<URL> {
        var matches = Set<URL>()
        for url in files {
            if Task.isCancelled { break }
            guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                  size <= 4_000_000,
                  let text = try? readText(url) else { continue }
            if text.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil {
                matches.insert(url)
            }
        }
        return matches
    }

    /// Reads a text file as UTF-8, falling back to whatever encoding Foundation detects.
    static func readText(_ url: URL) throws -> String {
        let data = try Data(contentsOf: url)
        if var text = String(data: data, encoding: .utf8) {
            if text.hasPrefix("\u{FEFF}") { text.removeFirst() }
            return text
        }
        var encoding = String.Encoding.utf8
        if let text = try? String(contentsOf: url, usedEncoding: &encoding) {
            return text
        }
        return String(decoding: data, as: UTF8.self)
    }
}
