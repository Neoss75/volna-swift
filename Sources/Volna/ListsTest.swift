#if DEBUG
import Foundation
import UIKit

extension Demo {
    /// Playlists from files, ReplayGain from tags, whole albums in the queue, tags and covers corrected by hand.
    static func listsTest(_ library: Library, _ player: Player, _ settings: Settings, _ check: (String, Bool, String) -> Void, _ wait: (Double) async -> Void) async {
        // the formats of playlists
        let m3u = MusicList.parse("#EXTM3U\n#EXTINF:215,Тартак - Понад хмарами\nD:\\Музыка\\Тартак\\01 Понад хмарами.flac\n../b/c.mp3\n")
        check("playlist: m3u", m3u == [.init(path: "D:/Музыка/Тартак/01 Понад хмарами.flac", title: "Тартак - Понад хмарами"), .init(path: "../b/c.mp3")], "\(m3u)")
        let pls = MusicList.parse("[playlist]\nFile2=b.mp3\nFile1=a.flac\nTitle1=A - One\nNumberOfEntries=2\n")
        check("playlist: pls", pls.map(\.path) == ["a.flac", "b.mp3"] && pls.first?.title == "A - One", "\(pls)")
        let wpl = MusicList.parse(#"<?wpl version="1.0"?><smil><body><seq><media src="..\Rock\Q &amp; A.mp3"/><media src='C:\x.wma' /></seq></body></smil>"#)
        check("playlist: wpl", wpl.map(\.path) == ["../Rock/Q & A.mp3", "C:/x.wma"], "\(wpl.map(\.path))")
        let xspf = MusicList.parse("<playlist><trackList><track><location>file:///C:/My%20Music/a.flac</location></track><track><location>file:///home/u/b.ogg</location></track></trackList></playlist>")
        check("playlist: xspf", xspf.map(\.path) == ["C:/My Music/a.flac", "/home/u/b.ogg"], "\(xspf.map(\.path))")
        check("playlist: radio or songs", MusicList.isRadio("#EXTM3U\nhttp://a.b/stream\nhttps://c.d/live\n") && !MusicList.isRadio(m3u.map(\.path).joined(separator: "\n")), "")

        // the songs of the player are found by their files and by "Artist - Title"
        let songs = library.tracks.filter { $0.cueStart == nil }
        if songs.count >= 3 {
            let a = songs[0], b = songs[1], c = songs[2]
            let entries: [MusicList.Entry] = [
                .init(path: "C:/Users/Me/Music/" + b.fileName),
                .init(path: "Нет такого файла.mp3", title: c.artist.isEmpty ? c.title : c.artist + " - " + c.title),
                .init(path: "../" + a.fileName.uppercased()),
                .init(path: "D:/Пропал/Совсем.flac"),
            ]
            let found = MusicList.match(entries, in: library.tracks)
            check("playlist: songs found", found.ids == [b.id, c.id, a.id] && found.missing == 1, "\(found.ids.count) missing \(found.missing)")
            let before = library.playlists.count
            let p = library.importPlaylist("Тест списка", entries)
            library.importPlaylist("Тест списка", Array(entries.prefix(1)))
            let now = library.playlists.first { $0.name == "Тест списка" }
            check("playlist: made and brought in again", p != nil && library.playlists.count == before + 1 && now?.keys == [b.id], "\(now?.keys.count ?? -1)")
            if let id = now?.id { library.deletePlaylist(id) }
        }

        // ReplayGain from tags
        let tags = ReplayGain.from(["REPLAYGAIN_TRACK_GAIN": "-6.50 dB", "REPLAYGAIN_ALBUM_GAIN": "+1,25 dB", "REPLAYGAIN_TRACK_PEAK": "0.988"])
        check("replaygain: tags", tags.track == -6.5 && tags.album == 1.25 && tags.trackPeak == 0.988, "\(tags)")
        let opus = ReplayGain.from(["R128_TRACK_GAIN": "-1280"])
        check("replaygain: opus", opus.track == 0, "\(opus)")
        func be(_ n: Int) -> [UInt8] { [UInt8(n >> 24 & 255), UInt8(n >> 16 & 255), UInt8(n >> 8 & 255), UInt8(n & 255)] }
        func safe(_ n: Int) -> [UInt8] { [UInt8(n >> 21 & 127), UInt8(n >> 14 & 127), UInt8(n >> 7 & 127), UInt8(n & 127)] }
        func ascii(_ s: String) -> [UInt8] { Array(s.utf8) }
        var f4: [UInt8] = [3]
        f4 += ascii("REPLAYGAIN_TRACK_GAIN")
        f4.append(0)
        f4 += ascii("-3.20 dB")
        var v4: [UInt8] = ascii("ID3") + [4, 0, 0]
        v4 += safe(10 + f4.count)
        v4 += ascii("TXXX") + safe(f4.count)
        v4 += [0, 0] + f4
        check("replaygain: ID3v2.4", ReplayGain.from(ReplayGain.id3(v4)).track == -3.2, "\(ReplayGain.id3(v4))")
        func wide(_ s: String) -> [UInt8] { [0xFF, 0xFE] + s.utf16.flatMap { [UInt8($0 & 255), UInt8($0 >> 8)] } }
        var f3: [UInt8] = [1]
        f3 += wide("replaygain_album_gain")
        f3 += [0, 0]
        f3 += wide("-7.10 dB")
        var v3: [UInt8] = ascii("ID3") + [3, 0, 0]
        v3 += safe(10 + f3.count + 20)
        v3 += ascii("TXXX") + be(f3.count)
        v3 += [0, 0] + f3
        v3 += [UInt8](repeating: 0, count: 20)
        check("replaygain: ID3v2.3", ReplayGain.from(ReplayGain.id3(v3)).album == -7.1, "\(ReplayGain.id3(v3))")
        func le(_ n: Int) -> [UInt8] { [UInt8(n & 255), UInt8(n >> 8 & 255), UInt8(n >> 16 & 255), UInt8(n >> 24 & 255)] }
        let lines: [[UInt8]] = ["TITLE=x", "REPLAYGAIN_TRACK_GAIN=-4.00 dB", "REPLAYGAIN_TRACK_PEAK=0.5"].map(ascii)
        var comment: [UInt8] = le(4) + ascii("test")
        comment += le(lines.count)
        for l in lines { comment += le(l.count) + l }
        var flac: [UInt8] = ascii("fLaC") + [0, 0, 0, 34]
        flac += [UInt8](repeating: 0, count: 34)
        flac += [0x84, 0, UInt8(comment.count >> 8), UInt8(comment.count & 255)]
        flac += comment
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("rg.flac")
        try? Data(flac).write(to: url)
        let read = ReplayGain.read(url)
        check("replaygain: FLAC", read.track == -4 && read.trackPeak == 0.5, "\(read)")

        var t = Track(id: UUID(), bookmark: Data(), path: "/rg.flac", title: "T", artist: "A", album: "", duration: 100, hasArtwork: false)
        t.gainDb = 2
        t.rgTrack = -6.5
        t.rgAlbum = -8
        t.rgPeak = 0.9
        var v = Settings.Values()
        let track = v.gain(t)
        v.replayGain = "album"
        let album = v.gain(t)
        v.replayGain = "off"
        let own = v.gain(t)
        t.rgTrack = 2
        v.replayGain = "track"
        let held = v.gain(t)
        check("replaygain: the gain used", track == -2.5 && album == -4 && own == 2 && held == 1.9, "\(String(describing: track)) \(String(describing: album)) \(String(describing: own)) \(String(describing: held))")

        // whole albums in the queue
        let ids = library.tracks.prefix(5).map(\.id)
        if ids.count == 5 {
            player.play(ids[0], from: [ids[0], ids[1]])
            await wait(0.5)
            player.playNext([ids[2], ids[3]])
            player.enqueue([ids[4]])
            check("queue: next and at the end", player.queue == [ids[0], ids[2], ids[3], ids[1], ids[4]] && player.qi == 0, "\(player.queue.count)")
            player.next()
            await wait(0.5)
            check("queue: plays the next one", player.current?.id == ids[2], player.current?.title ?? "-")
            player.clearQueue()
            check("queue: cleared", player.queue == [ids[2]] && player.qi == 0 && player.current?.id == ids[2], "\(player.queue.count)")
            let before = library.playlists.count
            let p = library.createPlaylist("Очередь тест", with: player.queue)
            check("queue: saved as a playlist", library.playlists.count == before + 1 && p.keys == [ids[2]], "")
            library.deletePlaylist(p.id)
            player.pause()
        }

        // new songs join the queue of all the songs, but not a shorter one
        if ids.count == 5 {
            let shuffled = player.shuffle
            func bring(_ name: String) async -> UUID? {
                let url = FileManager.default.temporaryDirectory.appendingPathComponent(name + ".wav")
                synth(url, rate: 44100, channels: 1, seconds: 1)
                await library.receive([url])
                await wait(1)
                return library.tracks.first { $0.relPath == name + ".wav" }?.id
            }
            if player.shuffle { player.toggleShuffle() }
            player.play(ids[1], from: library.tracks.map(\.id))
            let a = await bring("Черга А")
            check("queue: a new song joins all the songs", a != nil && player.queue.last == a && player.queue.count == library.tracks.count && player.current?.id == ids[1], "\(player.queue.count) \(library.tracks.count)")
            player.toggleShuffle()
            let b = await bring("Черга Б")
            check("queue: joins when shuffled", b.map { (player.queue.firstIndex(of: $0) ?? -1) > player.qi } == true && Set(player.queue) == Set(library.tracks.map(\.id)) && player.current?.id == ids[1], "\(player.queue.count) \(library.tracks.count)")
            player.toggleShuffle()
            check("queue: not shuffled any more", player.queue.last == b && player.queue.count == library.tracks.count, "\(player.queue.count)")
            player.play(ids[0], from: [ids[0], ids[1]])
            let c = await bring("Черга В")
            check("queue: a short one stays", c != nil && player.queue == [ids[0], ids[1]], "\(player.queue.count)")
            player.pause()
            library.remove(Set([a, b, c].compactMap { $0 }))
            if player.shuffle != shuffled { player.toggleShuffle() }
        }

        // tags corrected by hand stay; "Back from the file" brings the file's own
        if let s = library.tracks.first(where: { $0.cueStart == nil && $0.edited != true }) {
            library.edit(s.id, title: "Своё", artist: "Кто-то", album: "Альбом", trackNo: 7, genre: "Jazz")
            let e = library.track(s.id)
            check("editor: number and genre", e?.trackNo == 7 && e?.genre == "Jazz" && e?.edited == true, "")
            await library.restoreTags(s.id)
            let r = library.track(s.id)
            check("editor: back from the file", r?.title == s.title && r?.trackNo == s.trackNo && r?.genre == s.genre && r?.edited == false, r?.title ?? "-")
            if let bare = library.tracks.first(where: { !$0.hasArtwork }), let jpg = UIImageMaker.square() {
                let stamp = bare.artStamp ?? 0
                library.setCover(jpg, for: [bare.id])
                let c = library.track(bare.id)
                check("editor: cover by hand", c?.hasArtwork == true && c?.artStamp == stamp + 1 && ArtworkStore.image(for: bare.id) != nil, "")
                library.dropCover(bare.id)
            }
        }
    }
}

extension Demo {
    /// Treble, stereo width, reverberation and photos of artists.
    static func effectsTest(_ library: Library, _ player: Player, _ settings: Settings, _ check: (String, Bool, String) -> Void, _ wait: (Double) async -> Void) async {
        let g = player.graph
        settings.v.treble = 3
        settings.v.width = 150
        settings.v.reverb = "hall"
        check("effects: set", g.trebleNow == 3 && g.widthNow == 1.5 && g.reverbNow == .hall, "\(g.trebleNow) \(String(describing: g.widthNow)) \(String(describing: g.reverbNow))")
        var v = Settings.Values()
        v.treble = 6
        check("effects: treble on the curve", AudioGraph.response(v, at: 12000) > 4 && abs(AudioGraph.response(v, at: 100)) < 0.5, "")
        settings.v.direct = true
        check("effects: direct output skips them", g.widthNow == nil && g.reverbNow == nil, "")
        settings.v.direct = false
        settings.v.width = 100
        settings.v.crossfeed = 2
        check("crossfeed: on by itself", g.crossfeedNow == .medium && g.widthNow == 1, "\(g.crossfeedNow) \(String(describing: g.widthNow))")
        settings.v.mono = true
        check("crossfeed: not with mono", g.crossfeedNow == .off, "")
        settings.v.mono = false
        settings.v.width = 200
        if let t = library.tracks.first {
            player.play(t.id, from: [t.id])
            await wait(1.5)
            let a = player.position
            await wait(1)
            check("effects: the sound goes through them", player.isPlaying && player.position > a + 0.5, String(format: "%.2f → %.2f", a, player.position))
            player.pause()
        }
        settings.v.width = 100
        settings.v.crossfeed = 0
        settings.v.reverb = "off"
        settings.v.treble = 0
        check("DR: the meter's formula", abs((Analysis.dynamicRange(rms: Array(repeating: 0.1, count: 10), peaks: Array(repeating: 1, count: 10)) ?? 0) - 20) < 0.01
              && Analysis.dynamicRange(rms: [], peaks: []) == nil, "")
        if let t = library.tracks.first(where: { $0.dr != nil }) { check("DR: measured with the loudness", (t.dr ?? 0) > 0, "\(t.title) DR\(t.dr ?? -1)") }
        check("effects: off", g.widthNow == nil && g.reverbNow == nil && g.trebleNow == 0 && g.crossfeedNow == .off, "")

        check("artist photos: names in two alphabets", SongReading.sameName("Okean Elzy", "Океан Ельзи") && SongReading.sameName("Кино", "Kino")
              && !SongReading.sameName("Okean Elzy", "Ocean") && !SongReading.sameName("ABBA", "Abbey"), "")
        let deezer = { (n: String, fans: Int, photo: Bool) in
            ArtistPhotos.Artist(name: n, nb_fan: fans, picture_xl: photo ? "https://x/images/artist/1/a.jpg" : "https://x/images/artist//a.jpg")
        }
        let pairs = [("Монатик", "MONATIK"), ("Джамала", "Jamala"), ("Дзідзьо", "DZIDZIO"), ("Сергій Бабкін", "Serhii Babkin"), ("Го_А", "Go_A"),
                     ("Океан Ельзи", "Okean Elzy"), ("Владимир Высоцкий", "Vladimir Vysotsky"), ("Хардкисс", "The Hardkiss")]
        let missed = pairs.filter { ArtistPhotos.best([deezer($0.1, 5000, true)], $0.0) == nil }
        check("artist photos: Cyrillic names Deezer has in Latin", missed.isEmpty, "\(missed)")
        check("artist photos: strangers stay out", ArtistPhotos.best([deezer("Oksimoron", 5, true), deezer("Vv", 3722, true)], "Оксимирон") == nil
              && ArtistPhotos.best([deezer("Vv", 3722, true)], "ВВ") == nil, "")
        check("artist photos: a namesake with a photo wins over one without",
              ArtistPhotos.best([deezer("Тимати", 43, false), deezer("Timati", 178697, true)], "Тимати")?.artist.name == "Timati", "")
        check("artist photos: asked in Latin", ArtistPhotos.latinQuery("Джамала") == "jamala" && ArtistPhotos.latinQuery("ABBA") == nil, "")
        // photos of artists, with a pretend Deezer
        let photos = ArtistPhotos.shared
        ArtistPhotos.fake = { $0 == "Океан Ельзи" ? UIImageMaker.square() : nil }
        photos.reset()
        photos.want("Океан Ельзи")
        photos.want("Нікого немає")
        await wait(2)
        check("artist photos: found and not found", photos.image("ОКЕАН ЕЛЬЗИ") != nil && photos.image("Нікого немає") == nil && photos.found == 1, "\(photos.found)")
        settings.v.artistPhotos = false
        photos.want("Ще один")
        await wait(1)
        check("artist photos: off asks nothing", photos.found == 1 && photos.image("Ще один") == nil, "")
        settings.v.artistPhotos = true
        ArtistPhotos.fake = nil
        photos.reset()
    }
}

/// A small picture for the cover test.
enum UIImageMaker {
    static func square() -> Data? {
        let r = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40))
        return r.image { c in
            UIColor.systemTeal.setFill()
            c.fill(CGRect(x: 0, y: 0, width: 40, height: 40))
        }.jpegData(compressionQuality: 0.8)
    }
}
#endif
