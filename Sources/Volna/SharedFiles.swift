import AVFoundation
import CoreTransferable
import UniformTypeIdentifiers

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

    /// Only the sound of a video goes into the player.
    nonisolated static func isVideo(_ url: URL) -> Bool { ["mp4", "mov", "m4v", "3gp"].contains(url.pathExtension.lowercased()) }

    /// The sound of a video as it is there, without another compression; made anew only when an .m4a cannot hold it.
    /// `name`: for a video whose file is called by a random code.
    nonisolated static func takeSound(_ url: URL, into folder: URL, name: String) async -> Taken {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".m4a")
        defer { try? FileManager.default.removeItem(at: temp) }
        // a track does not keep its asset: without this one it has nothing to read
        let video = AVURLAsset(url: url)
        defer { withExtendedLifetime(video) {} }
        let sound = AVMutableComposition()
        guard let track = try? await video.loadTracks(withMediaType: .audio).first,
              let range = try? await track.load(.timeRange), range.duration.seconds > 0,
              let line = sound.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid),
              (try? line.insertTimeRange(range, of: track, at: .zero)) != nil else { return .failed }
        for preset in [AVAssetExportPresetPassthrough, AVAssetExportPresetAppleM4A] {
            guard let export = AVAssetExportSession(asset: sound, presetName: preset) else { continue }
            do {
                try await export.export(to: temp, as: .m4a)
                // whatever got into the file, the player must be able to play it
                if (try? AVAudioFile(forReading: temp))?.length ?? 0 > 0 { break }
            } catch { NSLog("video sound, %@: %@", preset, "\(error)") }
            try? FileManager.default.removeItem(at: temp)
        }
        guard FileManager.default.fileExists(atPath: temp.path) else { return .failed }
        if url.deletingLastPathComponent().lastPathComponent == "Inbox", !staysInPlace(url) { try? FileManager.default.removeItem(at: url) }
        let base = url.deletingPathExtension().lastPathComponent
        let code = base.count >= 20 && !base.contains(" ") && base.contains(where: \.isNumber)
        // two exports of one video differ in their dates only: the same size tells it is the same
        return place(temp, code ? name : base, "m4a", into: folder) { a, b in
            func size(_ p: String) -> Int? { (try? FileManager.default.attributesOfItem(atPath: p))?[.size] as? Int }
            return size(a) != nil && size(a) == size(b)
        }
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
        guard copied else { return .failed }
        // iOS puts files for the player into its «Inbox» and leaves them there
        if url.deletingLastPathComponent().lastPathComponent == "Inbox", !staysInPlace(url) { try? fm.removeItem(at: url) }

        return place(temp, url.deletingPathExtension().lastPathComponent, url.pathExtension, into: folder) { fm.contentsEqual(atPath: $0, andPath: $1) }
    }

    private nonisolated static func place(_ temp: URL, _ name: String, _ ext: String, into folder: URL, same: (String, String) -> Bool) -> Taken {
        let fm = FileManager.default
        guard (try? fm.createDirectory(at: folder, withIntermediateDirectories: true)) != nil else { return .failed }
        // a name with a dot in front would be hidden
        let base = name.drop { $0 == "." }
        for n in 1...999 {
            let name = (base.isEmpty ? "Song" : String(base)) + (n == 1 ? "" : " (\(n))") + "." + ext
            let to = folder.appendingPathComponent(name)
            if !fm.fileExists(atPath: to.path) {
                return (try? fm.moveItem(at: temp, to: to)) != nil ? .new(name) : .failed
            }
            if same(temp.path, to.path) { return .same(name) }
        }
        return .failed
    }
}

/// A video chosen in Photos: a copy for as long as its sound is being taken.
struct PickedVideo: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { received in
            let dir = FileManager.default.temporaryDirectory.appendingPathComponent("video-" + UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let to = dir.appendingPathComponent(received.file.lastPathComponent)
            try FileManager.default.copyItem(at: received.file, to: to)
            return PickedVideo(url: to)
        }
    }
}
