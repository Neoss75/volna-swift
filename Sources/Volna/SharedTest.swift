#if DEBUG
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

        library.remove(Set(library.tracks.filter { $0.folderID == Library.sharedID }.map(\.id)))
        try? fm.removeItem(at: folder)
        try? fm.removeItem(at: other)
    }
}
#endif
