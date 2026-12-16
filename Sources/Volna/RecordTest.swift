#if DEBUG
import AVFoundation
import Foundation

extension Demo {
    /// Recording the radio: a file for every song, the short pieces dropped, the files come into the library.
    static func recordTest(_ library: Library, _ check: (String, Bool, String) -> Void, _ wait: (Double) async -> Void) async {
        check("record: file names", RadioRecorder.fileName("AC/DC - T.N.T.", station: "Рок") == "AC_DC - T.N.T"
              && RadioRecorder.fileName(" ", station: "Рок FM").hasPrefix("Рок FM 20"), RadioRecorder.fileName("AC/DC - T.N.T.", station: "Рок"))
        let fm = FileManager.default
        try? fm.removeItem(at: RadioRecorder.folder)
        guard let f = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2) else { return check("record: format", false, "") }
        func tone(_ seconds: Double) -> AVAudioPCMBuffer? {
            let n = AVAudioFrameCount(seconds * f.sampleRate)
            guard let b = AVAudioPCMBuffer(pcmFormat: f, frameCapacity: n), let ch = b.floatChannelData else { return nil }
            b.frameLength = n
            for c in 0..<2 { for i in 0..<Int(n) { ch[c][i] = 0.2 * sin(Float(i) * 0.06) } }
            return b
        }
        try? fm.createDirectory(at: RadioRecorder.folder, withIntermediateDirectories: true)
        let left = RadioRecorder.folder.appendingPathComponent(".recording-left.m4a")
        fm.createFile(atPath: left.path, contents: Data([1, 2, 3]))
        check("record: an unfinished file is cleared at start", RadioRecorder.dropDrafts() == 1 && !fm.fileExists(atPath: left.path), "")
        let r = RadioRecorder()
        var savedCalls = 0
        r.onSaved = { savedCalls += 1 }
        r.start(station: "Тест FM", title: "Исполнитель - Первая")
        for _ in 0..<25 { if let b = tone(1) { r.feed(b) } }
        r.titled("Исполнитель - Вторая")
        for _ in 0..<5 { if let b = tone(1) { r.feed(b) } }
        // The next file should not be imported while the writer is still using it.
        func settle(_ done: () -> Bool) async {
            for _ in 0..<30 where !done() { await wait(0.5) }
            await wait(0.5)
        }
        func partialExists() -> Bool {
            ((try? fm.contentsOfDirectory(atPath: RadioRecorder.folder.path)) ?? []).contains { $0.hasPrefix(".recording-") }
        }
        await settle { savedCalls >= 1 && partialExists() }
        let importedWhileRecording = await library.addRecorded()
        check("record: import ignores the open file", partialExists() && importedWhileRecording == 1
              && library.tracks.filter { $0.folderID == Library.recordedID }.map(\.title) == ["Первая"], "")
        r.titled("")
        r.stop()
        // The writer queue must close and discard the short second file.
        await settle { !partialExists() }
        let files = ((try? fm.contentsOfDirectory(atPath: RadioRecorder.folder.path)) ?? []).sorted()
        let first = RadioRecorder.folder.appendingPathComponent("Исполнитель - Первая.m4a")
        let length = (try? AVAudioFile(forReading: first)).map { Double($0.length) / $0.fileFormat.sampleRate } ?? 0
        check("record: a file per song, short ones dropped", files == ["Исполнитель - Первая.m4a"] && abs(length - 25) < 0.5 && savedCalls == 1
              && r.saved == 1 && !r.on, "\(files) \(length) \(savedCalls)")

        // a piece without a name takes Shazam's
        r.start(station: "Тест FM", title: "")
        for _ in 0..<21 { if let b = tone(1) { r.feed(b) } }
        r.recognized("Кто-то - Узнанная")
        r.stop()
        await settle { savedCalls >= 2 }
        check("record: named by Shazam", fm.fileExists(atPath: RadioRecorder.folder.appendingPathComponent("Кто-то - Узнанная.m4a").path),
              "\(((try? fm.contentsOfDirectory(atPath: RadioRecorder.folder.path)) ?? []))")

        let n = await library.addRecorded()
        let songs = library.tracks.filter { $0.folderID == Library.recordedID }
        check("record: into the library", n == 1 && songs.count == 2 && songs.contains { $0.artist == "Исполнитель" && $0.title == "Первая" }, "\(n) \(songs.map(\.title))")
        // An unreadable folder is not an empty one. Keep the original song IDs for the queue.
        let folderPath = RadioRecorder.folder.path
        do {
            try fm.setAttributes([.posixPermissions: 0o000], ofItemAtPath: folderPath)
            await library.refreshOwn()
            try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folderPath)
            let remaining = library.tracks.filter { $0.folderID == Library.recordedID }
            check("record: unreadable folder keeps songs", Set(remaining.map(\.id)) == Set(songs.map(\.id)), "")
        } catch {
            try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folderPath)
            return check("record: lock recording folder", false, error.localizedDescription)
        }
        // deleted in «Files», not in the player: the song goes from the list on the next look
        let shazamed = RadioRecorder.folder.appendingPathComponent("Кто-то - Узнанная.m4a")
        try? fm.removeItem(at: shazamed)
        await library.refreshOwn()
        let kept = library.tracks.filter { $0.folderID == Library.recordedID }
        check("record: a file deleted outside goes from the list", kept.count == 1 && kept.first?.title == "Первая", "\(kept.map(\.title))")
        // the whole «Radio» folder deleted in «Files»: its songs go too
        let parked = RadioRecorder.folder.deletingLastPathComponent().appendingPathComponent(UUID().uuidString)
        try? fm.moveItem(at: RadioRecorder.folder, to: parked)
        await library.refreshOwn()
        check("record: a deleted folder empties the list", !library.tracks.contains { $0.folderID == Library.recordedID }, "")
        try? fm.moveItem(at: parked, to: RadioRecorder.folder)
        await library.addRecorded()
        let back = library.tracks.filter { $0.folderID == Library.recordedID }
        check("record: the file put back comes back", back.map(\.title) == ["Первая"], "\(back.map(\.title))")
        library.remove(Set(back.map(\.id)))
        check("record: the file goes with the song", !fm.fileExists(atPath: first.path), "")
        try? fm.removeItem(at: RadioRecorder.folder)
    }

    /// «What was just playing?»: the minutes kept in memory and the station's titles.
    static func recentTest(_ check: (String, Bool, String) -> Void) {
        let tail = RadioTail()
        guard let f = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2),
              let b = AVAudioPCMBuffer(pcmFormat: f, frameCapacity: 44100) else { return check("recent: format", false, "") }
        b.frameLength = 44100
        for c in 0..<2 { for i in 0..<44100 { b.floatChannelData![c][i] = 0.3 * sin(Float(i) * 0.05) } }
        for _ in 0..<40 { tail.feed(b) }
        tail.settle()
        let heard = tail.heard(delay: 5)
        check("recent: keeps what was heard", abs(heard - 35) < 0.5, String(format: "%.2f", heard))
        let now = tail.window(ago: 0, length: 10, delay: 5), old = tail.window(ago: 25, length: 10, delay: 5)
        check("recent: pieces of the past", now?.frameLength == 160_000 && old?.frameLength == 160_000
              && (now?.floatChannelData?[0][1000]).map { abs($0) <= 0.31 } == true, "")
        check("recent: not older than kept", tail.window(ago: 30, length: 10, delay: 5) == nil, "")
        for _ in 0..<200 { tail.feed(b) }
        tail.settle()
        check("recent: three minutes at most", abs(tail.heard(delay: 0) - RadioTail.capacity) < 0.5 && tail.window(ago: 160, length: 10, delay: 5) != nil
              && tail.window(ago: 170, length: 10, delay: 5) == nil, String(format: "%.2f", tail.heard(delay: 0)))
        tail.reset()
        tail.settle()
        check("recent: forgotten with the station", tail.heard(delay: 0) == 0, "")

        let t = Date()
        let told = RecentSongs.fromTitles([("Старое - Давно", t.addingTimeInterval(-900)), ("Скрябін - Старі фотографії", t.addingTimeInterval(-200)),
                                           ("Океан Ельзи - Обійми", t.addingTimeInterval(-10)), ("Скрябін - Старі фотографії", t.addingTimeInterval(-90))],
                                          station: "Тест FM", now: t)
        check("recent: the station's titles, newest first", told.map(\.song.title) == ["Обійми", "Старі фотографії"]
              && told.first?.song.artist == "Океан Ельзи" && told.allSatisfy(\.fromStation) && abs((told.last?.ago ?? 0) - 90) < 1,
              "\(told.map(\.song.title))")
        check("recent: when", RecentSongs.when(5) == tr("сейчас") && RecentSongs.when(45) == tr("{} с назад", "45") && RecentSongs.when(80) == tr("≈ {} мин назад", "1"), "")
    }

    /// When the player asks for a rating.
    static func rateTest(_ check: (String, Bool, String) -> Void) {
        let now = Date()
        check("rate: not before real use", !RateAsk.ready(days: 1, seconds: 9000, askedVersion: nil, askedAt: nil, version: "1.0")
              && !RateAsk.ready(days: 5, seconds: 3000, askedVersion: nil, askedAt: nil, version: "1.0"), "")
        check("rate: after three days and two hours", RateAsk.ready(days: 3, seconds: 7200, askedVersion: nil, askedAt: nil, version: "1.0"), "")
        check("rate: once per version, 120 days apart",
              !RateAsk.ready(days: 9, seconds: 9e5, askedVersion: "1.0", askedAt: now.addingTimeInterval(-200 * 86400), version: "1.0")
              && !RateAsk.ready(days: 9, seconds: 9e5, askedVersion: "0.9", askedAt: now.addingTimeInterval(-30 * 86400), version: "1.0", now: now)
              && RateAsk.ready(days: 9, seconds: 9e5, askedVersion: "0.9", askedAt: now.addingTimeInterval(-121 * 86400), version: "1.0", now: now), "")
    }

    /// What goes to ListenBrainz and when.
    static func scrobbleTest(_ check: (String, Bool, String) -> Void) {
        check("listenbrainz: when it counts", ListenBrainz.enough(20) == .infinity && ListenBrainz.enough(200) == 100 && ListenBrainz.enough(900) == 240, "")
        let t = Track(id: UUID(), bookmark: Data(), path: "", title: " Песня ", artist: "Исполнитель", album: "Альбом", duration: 180, hasArtwork: false)
        var none = t
        none.artist = ""
        let at = Date(timeIntervalSince1970: 1_800_000_000)
        guard let l = ListenBrainz.listen(t, at: at), let body = ListenBrainz.body([l], version: "1.0"),
              let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
              let first = (json["payload"] as? [[String: Any]])?.first, let meta = first["track_metadata"] as? [String: Any] else {
            return check("listenbrainz: the listen", false, "")
        }
        let info = meta["additional_info"] as? [String: Any]
        check("listenbrainz: the listen", ListenBrainz.listen(none, at: at) == nil && json["listen_type"] as? String == "single"
              && first["listened_at"] as? Int == 1_800_000_000 && meta["track_name"] as? String == "Песня" && meta["release_name"] as? String == "Альбом"
              && info?["duration_ms"] as? Int == 180_000 && info?["media_player"] as? String == "Volna", String(data: body, encoding: .utf8) ?? "")
        check("listenbrainz: many at once", (try? JSONSerialization.jsonObject(with: ListenBrainz.body([l, l], version: "") ?? Data()) as? [String: Any])?["listen_type"] as? String == "import", "")
    }
}
#endif
