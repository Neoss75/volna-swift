#if DEBUG
import AVFoundation
import Foundation
import UniformTypeIdentifiers

extension Demo {
    /// Songs from other apps: the copy, the same file twice, another file under the same name, removal.
    static func sharedTest(_ library: Library, _ check: (String, Bool, String) -> Void, _ wait: (Double) async -> Void) async {
        let fm = FileManager.default, folder = Library.sharedFolder
        try? fm.removeItem(at: folder)
        let other = fm.temporaryDirectory.appendingPathComponent("other-app", isDirectory: true)
        try? fm.removeItem(at: other)
        try? fm.createDirectory(at: other, withIntermediateDirectories: true)
        func songs() -> [String] { library.tracks.filter { $0.folderID == Library.sharedID }.compactMap(\.relPath).sorted() }

        // every format must be known to iOS as a sound, or «Volna» is not offered for it
        let strange = Library.audioExtensions.subtracting(["mp+", "mpp", "alac"]).filter { UTType(filenameExtension: $0)?.conforms(to: .audio) != true }
        check("shared: formats known to iOS", strange.isEmpty, "\(strange.sorted())")
        let types = (Bundle.main.infoDictionary?["CFBundleDocumentTypes"] as? [[String: Any]])?.first
        check("shared: offered for sounds", types?["LSItemContentTypes"] as? [String] == ["public.audio"], "")

        let one = other.appendingPathComponent("Гурт - Перша.wav"), two = other.appendingPathComponent("Гурт - Друга.wav")
        synth(one, rate: 44100, channels: 2, seconds: 2)
        synth(two, rate: 44100, channels: 1, seconds: 3)
        SharedFiles.open(one, library)
        SharedFiles.open(two, library)
        for _ in 0..<40 where songs().count < 2 { await wait(0.25) }
        check("shared: two songs at once", songs() == ["Гурт - Друга.wav", "Гурт - Перша.wav"], "\(songs())")
        check("shared: the other app keeps its file", fm.fileExists(atPath: one.path), "")
        // the messenger clears its files: the song still plays
        try? fm.removeItem(at: two)
        let kept = library.tracks.first { $0.relPath == "Гурт - Друга.wav" }.flatMap { library.open($0) }
        check("shared: plays without the original", kept.map { fm.fileExists(atPath: $0.url.path) } == true, "")

        await library.receive([one])
        check("shared: the same file once", songs().count == 2, "\(songs())")
        try? fm.removeItem(at: one)
        synth(one, rate: 48000, channels: 2, seconds: 4)
        await library.receive([one])
        check("shared: another file, the same name", songs().contains("Гурт - Перша (2).wav") && songs().count == 3, "\(songs())")

        let text = other.appendingPathComponent("notes.txt")
        try? Data("text".utf8).write(to: text)
        await library.receive([text])
        check("shared: not a song", songs().count == 3 && !fm.fileExists(atPath: folder.appendingPathComponent("notes.txt").path), "")

        // iOS may leave the file in «Inbox» of the player: it must not stay there twice
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0], inbox = docs.appendingPathComponent("Inbox", isDirectory: true)
        try? fm.createDirectory(at: inbox, withIntermediateDirectories: true)
        let sent = inbox.appendingPathComponent("Лист.wav")
        synth(sent, rate: 44100, channels: 1, seconds: 1)
        await library.receive([sent])
        check("shared: from Inbox", songs().contains("Лист.wav") && !fm.fileExists(atPath: sent.path), "\(songs())")
        check("shared: files of «Files» stay", SharedFiles.staysInPlace(docs.appendingPathComponent("a.mp3")) && !SharedFiles.staysInPlace(one)
              && SharedFiles.staysInPlace(URL(fileURLWithPath: "/private/var/mobile/Library/Mobile Documents/com~apple~CloudDocs/a.mp3")), "")

        // removing the song frees the room, sending it again brings it back
        if let t = library.tracks.first(where: { $0.relPath == "Лист.wav" }) { library.remove([t.id]) }
        check("shared: removed with its file", !songs().contains("Лист.wav") && !fm.fileExists(atPath: folder.appendingPathComponent("Лист.wav").path), "")
        synth(sent, rate: 44100, channels: 1, seconds: 1)
        await library.receive([sent])
        check("shared: sent again", songs().contains("Лист.wav"), "\(songs())")

        await videoTest(library, check, songs)

        library.remove(Set(library.tracks.filter { $0.folderID == Library.sharedID }.map(\.id)))
        try? fm.removeItem(at: folder)
        try? fm.removeItem(at: other)
    }

    /// Only the sound of a video; the files are made by scripts/simulator.sh.
    private static func videoTest(_ library: Library, _ check: (String, Bool, String) -> Void, _ songs: () -> [String]) async {
        let fm = FileManager.default, docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let clip = docs.appendingPathComponent("Клип.mp4"), pcm = docs.appendingPathComponent("Камера.mov"), mute = docs.appendingPathComponent("Немое.mp4")
        guard fm.fileExists(atPath: clip.path), fm.fileExists(atPath: pcm.path), fm.fileExists(atPath: mute.path) else {
            return check("video: test files", false, "")
        }
        func song(_ rel: String) -> Track? { library.tracks.first { $0.folderID == Library.sharedID && $0.relPath == rel } }
        await library.receive([clip])
        let t = song("Клип.m4a")
        let left = t.flatMap { library.open($0) }.map { AVURLAsset(url: $0.url) }
        let pictures = (try? await left?.loadTracks(withMediaType: .video))?.count ?? -1
        check("video: only the sound", t != nil && abs((t?.duration ?? 0) - 12) < 0.3 && pictures == 0, "\(songs()) \(t?.duration ?? 0) \(pictures)")
        check("video: the video stays", fm.fileExists(atPath: clip.path), "")
        // passed as it is, not compressed again: about the 128 kbit/s it had
        let kbps = Double(t?.size ?? 0) * 8 / max(1, t?.duration ?? 0) / 1000
        check("video: the sound is not made anew", kbps > 90 && kbps < 160, "\(kbps)")
        await library.receive([clip])
        check("video: the same one once", !songs().contains("Клип (2).m4a"), "\(songs())")
        await library.receive([pcm])
        check("video: uncompressed sound", abs((song("Камера.m4a")?.duration ?? 0) - 12) < 0.3, "\(song("Камера.m4a")?.duration ?? 0)")
        let before = songs().count
        await library.receive([mute])
        check("video: no sound in it", songs().count == before, "\(songs())")
        let coded = fm.temporaryDirectory.appendingPathComponent("v14044g50000c8a1b2c3d4e5f6.mp4")
        try? fm.copyItem(at: clip, to: coded)
        await library.receive([coded])
        check("video: a name instead of a code", song("Звук из видео.m4a") != nil, "\(songs())")
        try? fm.removeItem(at: coded)

        guard let t else { return }
        check("video: pieces for Shazam", library.open(t).map { SongFinder.signatures($0.url).count } == 1, "")
        SongFinder.fake = .notFound
        await SongFinder.find(t.id, library)
        check("video: not recognised", library.track(t.id)?.title == t.title, "")
        SongFinder.fake = .song(artist: "Гурт", title: "Справжня назва")
        await SongFinder.find(t.id, library)
        let named = library.track(t.id)
        check("video: recognised", named?.title == "Справжня назва" && named?.artist == "Гурт" && named?.album == "" && named?.edited == true, "\(named?.title ?? "")")
        Toaster.shared.message?.run?()
        check("video: recognition undone", library.track(t.id)?.title == t.title && library.track(t.id)?.edited != true, "\(library.track(t.id)?.title ?? "")")
        SongFinder.fake = nil
    }
}
#endif
