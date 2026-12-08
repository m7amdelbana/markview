import CoreServices
import Foundation

/// Watches a folder (recursively) with FSEvents and reports changed paths on the main queue.
final class FolderWatcher {
    struct Event {
        let path: String
        let flags: FSEventStreamEventFlags

        private func has(_ flag: Int) -> Bool { flags & FSEventStreamEventFlags(flag) != 0 }

        /// A folder or Markdown file was added, removed or renamed, so the tree may have changed.
        var affectsTree: Bool {
            if has(kFSEventStreamEventFlagMustScanSubDirs) || has(kFSEventStreamEventFlagRootChanged) {
                return true
            }
            let addedOrRemoved = has(kFSEventStreamEventFlagItemCreated)
                || has(kFSEventStreamEventFlagItemRemoved)
                || has(kFSEventStreamEventFlagItemRenamed)
            guard addedOrRemoved else { return false }
            return has(kFSEventStreamEventFlagItemIsDir) || FileScanner.isMarkdown(URL(fileURLWithPath: path))
        }
    }

    private let handler: ([Event]) -> Void
    private var stream: FSEventStreamRef?

    init?(url: URL, handler: @escaping ([Event]) -> Void) {
        self.handler = handler

        var context = FSEventStreamContext(
            version: 0,
            info: nil,
            retain: nil,
            release: nil,
            copyDescription: nil
        )
        context.info = Unmanaged.passUnretained(self).toOpaque()

        let callback: FSEventStreamCallback = { _, info, count, paths, flags, _ in
            guard let info else { return }
            let watcher = Unmanaged<FolderWatcher>.fromOpaque(info).takeUnretainedValue()
            let list = unsafeBitCast(paths, to: NSArray.self) as? [String] ?? []
            var events: [Event] = []
            events.reserveCapacity(count)
            for index in 0..<min(count, list.count) {
                events.append(Event(path: list[index], flags: flags[index]))
            }
            watcher.handler(events)
        }

        let flags = FSEventStreamCreateFlags(
            kFSEventStreamCreateFlagFileEvents
                | kFSEventStreamCreateFlagUseCFTypes
                | kFSEventStreamCreateFlagNoDefer
                | kFSEventStreamCreateFlagWatchRoot
        )
        guard let stream = FSEventStreamCreate(
            kCFAllocatorDefault,
            callback,
            &context,
            [url.path] as CFArray,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
            0.2,
            flags
        ) else { return nil }

        self.stream = stream
        FSEventStreamSetDispatchQueue(stream, DispatchQueue.main)
        FSEventStreamStart(stream)
    }

    deinit {
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
    }
}
