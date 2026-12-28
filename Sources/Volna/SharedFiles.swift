import Foundation

/// Songs other apps give to the player: «Share» → «Volna», for example from a messenger or the mail.
@MainActor
enum SharedFiles {
    private static var queue: [URL] = []
    private static var waiting: Task<Void, Never>?

    /// Several files come one by one: they are added together, with one message.
    static func open(_ url: URL, _ library: Library) {
        guard url.isFileURL else { return }
        queue.append(url)
        waiting?.cancel()
        waiting = Task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            waiting = nil
            let urls = queue
            queue = []
            await library.receive(urls)
        }
    }

    enum Taken: Equatable { case new(String), same(String), failed }

    /// Files that stay where they are: iCloud Drive, «On My iPhone», a plugged drive and the player's own folder.
    /// Everything else belongs to another app, which may delete it any time, so it is copied.
    nonisolated static func staysInPlace(_ url: URL) -> Bool {
        let path = url.resolvingSymlinksInPath().path
        if ["/Mobile Documents/", "/File Provider Storage/", "/LiveFiles/"].contains(where: path.contains) { return true }
        let own = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].resolvingSymlinksInPath().path + "/"
        return path.hasPrefix(own) && !path.hasPrefix(own + "Inbox/")
    }

    /// Puts a copy of the file into the folder; the same file sent twice is kept once.
    nonisolated static func take(_ url: URL, into folder: URL) -> Taken {
        guard Library.audioExtensions.contains(url.pathExtension.lowercased()) else { return .failed }
        let fm = FileManager.default
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        // whole or not at all: the folder is watched, half a song must not be seen there
        let temp = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: temp) }
        var copied = false
        NSFileCoordinator().coordinate(readingItemAt: url, options: .withoutChanges, error: nil) { u in
            do {
                try fm.copyItem(at: u, to: temp)
                copied = true
            } catch {}
        }
        guard copied, (try? fm.createDirectory(at: folder, withIntermediateDirectories: true)) != nil else { return .failed }
        // iOS puts files for the player into its «Inbox» and leaves them there
        if url.deletingLastPathComponent().lastPathComponent == "Inbox", !staysInPlace(url) { try? fm.removeItem(at: url) }

        // a name with a dot in front would be hidden
        let base = url.deletingPathExtension().lastPathComponent.drop { $0 == "." }, ext = url.pathExtension
        for n in 1...999 {
            let name = (base.isEmpty ? "Song" : String(base)) + (n == 1 ? "" : " (\(n))") + "." + ext
            let to = folder.appendingPathComponent(name)
            if !fm.fileExists(atPath: to.path) {
                return (try? fm.moveItem(at: temp, to: to)) != nil ? .new(name) : .failed
            }
            if fm.contentsEqual(atPath: temp.path, andPath: to.path) { return .same(name) }
        }
        return .failed
    }
}
