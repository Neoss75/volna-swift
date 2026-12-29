import Foundation
import UIKit

/// Keeps a security-scoped file open for reading; closes the access when released.
final class FileAccess: @unchecked Sendable {
    let url: URL
    private let scope: URL?

    init(url: URL, scope: URL) {
        self.url = url
        self.scope = scope.startAccessingSecurityScopedResource() ? scope : nil
    }

    deinit { scope?.stopAccessingSecurityScopedResource() }
}

/// The song list, favourites and playlists. Files are referenced through security-scoped bookmarks, never copied.
@MainActor
final class Library: ObservableObject {
    @Published private(set) var tracks: [Track] = [] { didSet { unsaved.insert("library.json") } }
    @Published private(set) var favourites: Set<UUID> = [] { didSet { unsaved.insert("favourites.json") } }
    @Published private(set) var playlists: [Playlist] = [] { didSet { unsaved.insert("playlists.json") } }
    @Published private(set) var importing = false

    private(set) var folders: [FolderRef] = [] { didSet { unsaved.insert("folders.json") } }
    /// Songs of a watched folder that the user took out of the player: a refresh must not bring them back.
    private var hidden: Set<String> = [] { didSet { unsaved.insert("hidden.json") } }
    @Published private(set) var refreshing = false
    /// Songs from a backup whose files are not in the player yet: recognised when they are added.
    @Published private(set) var waiting: [BackupSong] = [] { didSet { unsaved.insert("waiting.json") } }
    /// Old marks of songs from a backup and their new ones.
    var onAdopt: (([UUID: UUID]) -> Void)?
    private var index: [UUID: Int] = [:]
    private let dir: URL
    private var saveTask: Task<Void, Never>?
    /// The files that differ from what is on disk: a like does not write megabytes of songs again.
    private var unsaved: Set<String> = []
    /// Told once that saving failed, until it works again.
    private var saveWarned = false

    var onRemove: ((Set<UUID>) -> Void)?
    var onAdd: (([UUID]) -> Void)?

    nonisolated static let audioExtensions: Set<String> = ["mp3", "m4a", "m4b", "aac", "flac", "wav", "aif", "aiff", "alac", "caf", "opus", "ogg", "oga",
                                                                  "wv", "ape", "mpc", "mp+", "mpp", "tta"]

    /// Songs sent from a computer over Wi-Fi live inside the player, in «Files» → «On My iPhone» → «Volna» → «Wi-Fi».
    static let wifiID = UUID(uuidString: "5A1F0000-0000-4000-8000-00000000F1F1")!
    nonisolated static var wifiFolder: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Wi-Fi", isDirectory: true)
    }

    /// Songs recorded from the radio, «Files» → «Volna» → «Radio»; watched like the Wi-Fi folder.
    static let recordedID = UUID(uuidString: "5A1F0000-0000-4000-8000-00000000AD10")!

    /// Songs other apps gave through «Share», «Files» → «Volna» → «Shared»; see `SharedFiles`.
    static let sharedID = UUID(uuidString: "5A1F0000-0000-4000-8000-000000005A4E")!
    nonisolated static var sharedFolder: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Shared", isDirectory: true)
    }

    /// Folders inside the player: their files go with their songs.
    static func ownFolder(_ id: UUID?) -> URL? {
        if id == wifiID { return wifiFolder }
        if id == recordedID { return RadioRecorder.folder }
        if id == sharedID { return sharedFolder }
        return nil
    }

    /// The file of a song in one of those folders.
    static func ownFile(_ t: Track) -> URL? {
        guard let root = ownFolder(t.folderID), let rel = t.relPath else { return nil }
        return root.appendingPathComponent(rel)
    }

    init() {
        dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        tracks = load("library.json") ?? []
        favourites = load("favourites.json") ?? []
        playlists = load("playlists.json") ?? []
        folders = load("folders.json") ?? []
        hidden = load("hidden.json") ?? []
        waiting = load("waiting.json") ?? []
        unsaved = []
        reindex()
        emptyBin()
        Task { await refreshOldEntries() }
    }

    func track(_ id: UUID?) -> Track? {
        guard let id, let i = index[id], i < tracks.count else { return nil }
        return tracks[i]
    }

    func update(_ id: UUID, _ change: (inout Track) -> Void) {
        guard let i = index[id] else { return }
        change(&tracks[i])
        scheduleSave()
    }

    private func reindex() {
        index = Dictionary(tracks.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { a, _ in a })
        // new songs may be the ones a backup is waiting for
        if !waiting.isEmpty { Task { [weak self] in self?.adopt() } }
    }

    // MARK: - Backup

    /// Returns how many songs of the backup are in the player now.
    func restore(favourites fav: [UUID], playlists list: [Playlist], songs: [BackupSong]) -> Int {
        favourites.formUnion(fav)
        for p in list {
            if let i = playlists.firstIndex(where: { $0.id == p.id }) { playlists[i] = p } else { playlists.append(p) }
        }
        let fresh = Set(songs.map(\.id))
        waiting = waiting.filter { !fresh.contains($0.id) } + songs
        let before = waiting.count
        adopt()
        saveNow()
        return before - waiting.count
    }

    /// Copies of one song: their likes, playlists and statistics go to the one that stays.
    func merge(keep: UUID, drop: [UUID]) {
        let gone = Set(drop)
        guard !gone.isEmpty else { return }
        if !favourites.isDisjoint(with: gone) { favourites.insert(keep) }
        favourites.subtract(gone)
        for i in playlists.indices {
            var seen = Set<UUID>()
            playlists[i].keys = playlists[i].keys.map { gone.contains($0) ? keep : $0 }.filter { seen.insert($0).inserted }
        }
        if LyricsStore.load(keep) == nil, let l = drop.lazy.compactMap({ LyricsStore.load($0) }).first { LyricsStore.save(l, id: keep) }
        onAdopt?(Dictionary(uniqueKeysWithValues: drop.map { ($0, keep) }))
        scheduleSave()
    }

    #if DEBUG
    /// The App Store screenshots start from an empty player.
    func clearForDemo() {
        tracks = []
        favourites = []
        playlists = []
        waiting = []
        reindex()
        saveNow()
    }
    #endif

    func forgetWaiting() {
        waiting = []
        saveNow()
    }

    /// Gives the songs of a backup back their favourites, playlists, lyrics and corrected names.
    func adopt() {
        guard !waiting.isEmpty, !tracks.isEmpty else { return }
        var byFile: [String: [Track]] = [:], byName: [String: [Track]] = [:]
        for t in tracks {
            byFile[t.fileName.lowercased(), default: []].append(t)
            byName[SongReading.normal(t.artist) + "|" + SongReading.normal(t.title), default: []].append(t)
        }
        var map: [UUID: UUID] = [:], left: [BackupSong] = [], taken = Set<UUID>()
        for s in waiting {
            let t: Track? = {
                if let t = track(s.id), !taken.contains(t.id) { return t }
                let same = (byFile[s.file.lowercased()] ?? []).filter { !taken.contains($0.id) && $0.cueStart == s.cueStart }
                if let t = same.first(where: { $0.size != nil && $0.size == s.size }) { return t }
                if let t = same.first(where: { $0.size == nil || s.size == nil || abs($0.duration - s.duration) < 2 }) { return t }
                // the file was renamed: the same artist and title, the same length
                return (byName[SongReading.normal(s.artist) + "|" + SongReading.normal(s.title)] ?? [])
                    .first { !taken.contains($0.id) && $0.cueStart == s.cueStart && abs($0.duration - s.duration) < 2 }
            }()
            guard let t else {
                left.append(s)
                continue
            }
            taken.insert(t.id)
            if s.id != t.id { map[s.id] = t.id }
            if let l = s.lyrics, LyricsStore.load(t.id) == nil { LyricsStore.save(l, id: t.id) }
            if s.edited == true, t.edited != true {
                update(t.id) {
                    $0.title = s.title
                    $0.artist = s.artist
                    $0.album = s.album
                    if s.trackNo != nil { $0.trackNo = s.trackNo }
                    if s.genre != nil { $0.genre = s.genre }
                    $0.edited = true
                }
            }
        }
        guard left.count != waiting.count else { return }
        waiting = left
        if !map.isEmpty {
            favourites = Set(favourites.map { map[$0] ?? $0 })
            for i in playlists.indices { playlists[i].keys = playlists[i].keys.map { map[$0] ?? $0 } }
            onAdopt?(map)
        }
        scheduleSave()
    }

    // MARK: - Adding

    /// Files and folders picked in the system document picker; .lrc files become lyrics of the song with the same name.
    func add(urls: [URL]) async {
        importing = true
        defer { importing = false; saveNow() }
        var added = 0, duplicates = 0, failed = 0, cut = 0, lonely = 0
        var lyrics: [(String, String)] = []

        func count(_ r: AddResult) {
            switch r {
            case .added: added += 1
            case .duplicate: duplicates += 1
            case .failed: failed += 1
            case .cut(let n):
                added += n
                cut += 1
            }
        }
        // .cue sheets picked together with their files
        var sheets: [String: (CueSheet, CueSheet.File)] = [:]
        let names = urls.map(\.lastPathComponent).filter { !$0.lowercased().hasSuffix(".cue") }
        for url in urls where url.pathExtension.lowercased() == "cue" {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            guard let d = try? Data(contentsOf: url) else {
                failed += 1
                continue
            }
            let sheet = CueSheet(CueSheet.text(d)), found = sheet.match(names, sheet: url.lastPathComponent)
            for m in found { sheets[m.name] = (sheet, m.file) }
            if found.isEmpty {
                // the long file may be in the player already
                let here = tracks.filter { $0.cueStart == nil }
                let known = sheet.match(here.map(\.fileName), sheet: url.lastPathComponent)
                if known.isEmpty { lonely += 1 }
                for m in known {
                    if let t = here.first(where: { $0.fileName == m.name }) {
                        let file = open(t)
                        if let file, let folder = t.folderID { count(await addCue(sheet, m.file, file.url, bookmark: Data(), folder: folder, relPath: t.relPath, label: t.folder)) }
                        else if let file { count(await addCue(sheet, m.file, file.url, bookmark: t.bookmark, folder: nil, relPath: nil, label: nil)) }
                    }
                }
            }
        }

        for url in urls where url.pathExtension.lowercased() != "cue" {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            let isDir = (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true

            if isDir {
                guard let folder = remember(folder: url) else { failed += 1; continue }
                hidden = hidden.filter { !$0.hasPrefix(folder.id.uuidString) } // added again on purpose
                let files = await Task.detached { Self.scan(url) }.value.files, cues = Self.cues(files)
                for f in files where f.url.pathExtension.lowercased() != "cue" {
                    if f.url.pathExtension.lowercased() == "lrc" {
                        if let text = Self.readText(f.url) { lyrics.append((f.url.deletingPathExtension().lastPathComponent, text)) }
                        continue
                    }
                    let label = ([folder.name] + f.rel.split(separator: "/").dropLast().map(String.init)).joined(separator: " / ")
                    if let (sheet, part) = cues[f.rel], sheet.songs(of: part) != nil {
                        count(await addCue(sheet, part, f.url, bookmark: Data(), folder: folder.id, relPath: f.rel, label: label))
                    } else {
                        count(await addFile(f.url, bookmark: Data(), folder: folder, relPath: f.rel, label: label))
                    }
                }
            } else if url.pathExtension.lowercased() == "lrc" {
                if let text = Self.readText(url) { lyrics.append((url.deletingPathExtension().lastPathComponent, text)) }
            } else {
                guard let bookmark = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) else { failed += 1; continue }
                if let (sheet, part) = sheets[url.lastPathComponent], sheet.songs(of: part) != nil {
                    count(await addCue(sheet, part, url, bookmark: bookmark, folder: nil, relPath: nil, label: nil))
                } else {
                    count(await addFile(url, bookmark: bookmark, folder: nil, relPath: nil, label: nil))
                }
            }
        }

        for (name, text) in lyrics {
            for t in tracks where t.cueStart == nil && t.baseName.caseInsensitiveCompare(name) == .orderedSame {
                LyricsStore.save(Lyrics(text: text, source: "файл .lrc"), id: t.id)
            }
        }
        if added > 0 { adopt() }
        if lonely > 0, added == 0 { return toast(tr("Выберите вместе с .cue сам музыкальный файл или добавьте папку целиком")) }
        report(added: added, duplicates: duplicates, failed: failed, cut: cut)
    }

    private enum AddResult: Equatable { case added, duplicate, failed, cut(Int) }

    /// The .cue sheets of a folder: which file each of them describes.
    private nonisolated static func cues(_ files: [(url: URL, rel: String)]) -> [String: (CueSheet, CueSheet.File)] {
        func dir(_ rel: String) -> String { (rel as NSString).deletingLastPathComponent }
        var out: [String: (CueSheet, CueSheet.File)] = [:]
        for c in files where c.url.pathExtension.lowercased() == "cue" {
            guard let d = try? Data(contentsOf: c.url), d.count < 1_000_000 else { continue }
            let near = files.filter { audioExtensions.contains($0.url.pathExtension.lowercased()) && dir($0.rel) == dir(c.rel) }
            let sheet = CueSheet(CueSheet.text(d))
            for m in sheet.match(near.map(\.url.lastPathComponent), sheet: c.url.lastPathComponent) {
                if let f = near.first(where: { $0.url.lastPathComponent == m.name }) { out[f.rel] = (sheet, m.file) }
            }
        }
        return out
    }

    /// One long file becomes several songs. If the whole file was a song before, they take its place.
    private func addCue(_ sheet: CueSheet, _ part: CueSheet.File, _ url: URL, bookmark: Data, folder: UUID?, relPath: String?, label: String?) async -> AddResult {
        guard let songs = sheet.songs(of: part) else { return .failed }
        let path = url.resolvingSymlinksInPath().path
        if tracks.contains(where: { $0.path == path && $0.cueStart != nil }) { return .duplicate }
        let meta = await MetadataReader.read(url: url)
        guard meta.duration > 0, !tracks.contains(where: { $0.path == path && $0.cueStart != nil }) else { return meta.duration > 0 ? .duplicate : .failed }
        let list = songs.filter { $0.start < meta.duration - 0.5 }
        guard list.count > 1 else { return .failed }
        var fresh: [Track] = []
        for (i, s) in list.enumerated() {
            let end = i + 1 < list.count ? list[i + 1].start : nil
            var t = Track(id: UUID(), bookmark: bookmark, path: path, title: "", artist: "", album: "", duration: (end ?? meta.duration) - s.start, hasArtwork: false)
            t.folderID = folder
            t.relPath = relPath
            t.folder = label
            t.addedAt = Date()
            t.cueStart = s.start
            t.cueEnd = end
            t.cueTitle = s.title.isEmpty ? tr("Дорожка {}", "\(s.number)") : TagCleaner.clean(s.title)
            t.cueArtist = TagCleaner.clean(s.artist.isEmpty ? (sheet.artist.isEmpty ? meta.artist ?? "" : sheet.artist) : s.artist)
            t.cueAlbum = TagCleaner.clean(sheet.title.isEmpty ? meta.album ?? "" : sheet.title)
            t.trackNo = s.number
            apply(meta, to: &t)
            fresh.append(t)
        }
        let whole = Set(tracks.filter { $0.path == path && $0.cueStart == nil }.map(\.id))
        let at = tracks.firstIndex { whole.contains($0.id) } ?? tracks.count
        tracks.removeAll { whole.contains($0.id) }
        tracks.insert(contentsOf: fresh, at: min(at, tracks.count))
        reindex()
        if !whole.isEmpty { onRemove?(whole) }
        onAdd?(fresh.map(\.id))
        scheduleSave()
        return .cut(fresh.count)
    }

    private func addFile(_ url: URL, bookmark: Data, folder: FolderRef?, relPath: String?, label: String?) async -> AddResult {
        let path = url.resolvingSymlinksInPath().path
        if tracks.contains(where: { $0.path == path }) { return .duplicate }
        if let sheet = await Task.detached(operation: { CueSheet.embedded(in: url) }).value, let part = sheet.files.first, sheet.songs(of: part) != nil {
            return await addCue(sheet, part, url, bookmark: bookmark, folder: folder?.id, relPath: relPath, label: label)
        }
        let meta = await MetadataReader.read(url: url)
        // the same file could have been added while its tags were being read
        if tracks.contains(where: { $0.path == path }) { return .duplicate }
        var t = Track(id: UUID(), bookmark: bookmark, path: path, title: "", artist: "", album: "", duration: 0, hasArtwork: false)
        t.folderID = folder?.id
        t.relPath = relPath
        t.folder = label
        t.addedAt = Date()
        apply(meta, to: &t)
        tracks.append(t)
        index[t.id] = tracks.count - 1
        onAdd?([t.id])
        if let text = meta.lyrics { LyricsStore.save(Lyrics(text: text, source: "из файла"), id: t.id) }
        scheduleSave()
        return .added
    }

    private func apply(_ meta: TrackMeta, to t: inout Track) {
        let guess = TagCleaner.split(fileName: t.fileName)
        if t.edited != true {
            t.title = meta.title ?? guess.title
            t.artist = meta.artist ?? guess.artist
            t.album = meta.album ?? t.folder?.components(separatedBy: " / ").last ?? ""
            (t.title, t.artist) = SongReading.separate(title: t.title, artist: t.artist)
        }
        if t.cueStart != nil {
            // one song of a long file: the tags of the file are about all of it
            if t.edited != true {
                t.title = t.cueTitle ?? t.title
                t.artist = t.cueArtist ?? ""
                t.album = t.cueAlbum ?? ""
            }
        } else {
            if t.edited != true { t.trackNo = meta.trackNo }
            if meta.duration > 0 { t.duration = meta.duration }
        }
        if let art = meta.artwork { t.hasArtwork = ArtworkStore.save(art, id: t.id); t.artOnline = false }
        t.ext = meta.header.ext
        t.size = t.cueStart != nil && meta.duration > 0 ? Int(Double(meta.header.size) * t.duration / meta.duration) : meta.header.size
        t.sampleRate = meta.header.sampleRate
        t.bits = meta.header.bits
        t.kbps = meta.header.kbps
        t.vbr = meta.header.vbr
        t.tagBytes = t.cueStart != nil ? 0 : meta.header.tagBytes
        if t.edited != true { t.genre = meta.genre }
        t.rgTrack = meta.replayGain.track
        t.rgAlbum = meta.replayGain.album
        t.rgPeak = meta.replayGain.trackPeak
        t.rgAlbumPeak = meta.replayGain.albumPeak
        t.metaVersion = Track.currentMeta
    }

    /// Songs saved by an older build: read their tags again to fill in the format line and clean the titles.
    private func refreshOldEntries() async {
        // Ogg files added before the player could read them have no format yet
        for t in tracks where t.metaVersion != Track.currentMeta || (OggFile.handles(t.path) && t.sampleRate == nil) {
            guard let access = open(t) else { continue }
            let meta = await MetadataReader.read(url: access.url)
            update(t.id) { self.apply(meta, to: &$0) }
            if let text = meta.lyrics, LyricsStore.load(t.id) == nil { LyricsStore.save(Lyrics(text: text, source: "из файла"), id: t.id) }
        }
    }

    /// Looks for new songs in the folders added earlier (or only in one of them); says how many were added.
    @discardableResult
    func refreshFolders(quiet: Bool, only: UUID? = nil) async -> Int {
        guard !refreshing, !importing, !folders.isEmpty else {
            if !quiet, folders.isEmpty { toast(tr("Папок пока нет. Добавьте папку целиком")) }
            return 0
        }
        refreshing = true
        defer { refreshing = false }
        var added = 0, gone = 0
        for folder in folders where only == nil || folder.id == only {
            var stale = false
            guard let root = folderURL(folder, stale: &stale) else { continue }
            let access = FileAccess(url: root, scope: root)
            let (files, complete) = await Task.detached(priority: .utility) { Self.scan(access.url) }.value
            // a recording or a song sent over Wi-Fi deleted in «Files»: its song goes from the list too
            if complete, Self.ownFolder(folder.id) != nil {
                let present = Set(files.map(\.rel))
                let missing = Set(tracks.filter { $0.folderID == folder.id && !present.contains($0.relPath ?? "") }.map(\.id))
                if !missing.isEmpty {
                    dropGone(missing)
                    gone += missing.count
                }
            }
            let known = Set(tracks.filter { $0.folderID == folder.id }.compactMap(\.relPath)), cues = Self.cues(files)
            let cutAlready = Set(tracks.filter { $0.folderID == folder.id && $0.cueStart != nil }.compactMap(\.relPath))
            for f in files where !["lrc", "cue"].contains(f.url.pathExtension.lowercased()) {
                let sheet = cues[f.rel].flatMap { $0.0.songs(of: $0.1) != nil ? $0 : nil }
                // a sheet has appeared next to a long file
                let toCut = sheet != nil && !cutAlready.contains(f.rel)
                if known.contains(f.rel) && !toCut || hidden.contains(Self.hiddenKey(folder.id, f.rel)) { continue }
                let label = ([folder.name] + f.rel.split(separator: "/").dropLast().map(String.init)).joined(separator: " / ")
                let result: AddResult
                if let sheet {
                    result = await addCue(sheet.0, sheet.1, f.url, bookmark: Data(), folder: folder.id, relPath: f.rel, label: label)
                } else {
                    result = await addFile(f.url, bookmark: Data(), folder: folder, relPath: f.rel, label: label)
                }
                switch result {
                case .added: added += 1
                case .cut(let n): added += n
                default: break
                }
            }
            withExtendedLifetime(access) {}
        }
        if added > 0 || gone > 0 {
            if added > 0 { adopt() }
            saveNow()
            if only == nil, added > 0 { toast(tr("Новые песни в папках: {}", "\(added)")) }
        } else if !quiet {
            toast(tr("Новых песен в папках нет"))
        }
        return added
    }

    /// Songs whose files were deleted outside the player. Nothing to hide or undo: the files are already gone,
    /// and a file put back under the same name is a new song.
    private func dropGone(_ ids: Set<UUID>) {
        tracks.removeAll { ids.contains($0.id) }
        reindex()
        onRemove?(ids)
    }

    /// Only the folders inside the player (radio recordings, Wi-Fi, other apps), for when the other folders are not refreshed.
    func refreshOwn() async {
        while refreshing || importing { try? await Task.sleep(for: .milliseconds(300)) }
        for id in [Self.wifiID, Self.recordedID, Self.sharedID] where folders.contains(where: { $0.id == id }) {
            await refreshFolders(quiet: true, only: id)
        }
    }

    /// Takes the songs that came over Wi-Fi into the list: their folder is watched like any other.
    @discardableResult
    func addReceived() async -> Int {
        if !folders.contains(where: { $0.id == Self.wifiID }) {
            folders.append(FolderRef(id: Self.wifiID, bookmark: Data(), path: Self.wifiFolder.path, name: "Wi-Fi"))
            saveNow()
        }
        while refreshing || importing { try? await Task.sleep(for: .milliseconds(300)) }
        return await refreshFolders(quiet: true, only: Self.wifiID)
    }

    /// Takes the songs recorded from the radio into the list.
    @discardableResult
    func addRecorded() async -> Int {
        if !folders.contains(where: { $0.id == Self.recordedID }) {
            folders.append(FolderRef(id: Self.recordedID, bookmark: Data(), path: RadioRecorder.folder.path, name: tr("Записи радио")))
            saveNow()
        }
        // a removed recording takes its file along, so a file there now is a new one, even under an old name
        hidden = hidden.filter { !$0.hasPrefix(Self.recordedID.uuidString + "/") }
        while refreshing || importing { try? await Task.sleep(for: .milliseconds(300)) }
        return await refreshFolders(quiet: true, only: Self.recordedID)
    }

    /// Songs from other apps, see `SharedFiles`.
    func receive(_ urls: [URL]) async {
        let stay = urls.filter { SharedFiles.staysInPlace($0) && !SharedFiles.isVideo($0) }, copy = urls.filter { !stay.contains($0) }
        if !copy.isEmpty {
            let folder = Self.sharedFolder
            if copy.contains(where: SharedFiles.isVideo) { toast(tr("Достаю звук из видео…")) }
            let name = tr("Звук из видео")
            let taken = await Task.detached {
                var out: [SharedFiles.Taken] = []
                for u in copy {
                    out.append(SharedFiles.isVideo(u) ? await SharedFiles.takeSound(u, into: folder, name: name) : SharedFiles.take(u, into: folder))
                }
                return out
            }.value
            if !folders.contains(where: { $0.id == Self.sharedID }) {
                folders.append(FolderRef(id: Self.sharedID, bookmark: Data(), path: folder.path, name: tr("Из других приложений")))
                saveNow()
            }
            // a removed song takes its file along, so a file there now is a new one, even under an old name
            hidden = hidden.filter { !$0.hasPrefix(Self.sharedID.uuidString + "/") }
            while refreshing || importing { try? await Task.sleep(for: .milliseconds(300)) }
            await refreshFolders(quiet: true, only: Self.sharedID)
            var added = 0, same = 0, failed = 0
            for t in taken {
                switch t {
                case .new: added += 1
                case .same: same += 1
                case .failed: failed += 1
                }
            }
            // the file of a video says nothing about the song: Shazam may know it, but only if the user asks
            if urls.count == 1, SharedFiles.isVideo(urls[0]), case .new(let rel)? = taken.first,
               let t = tracks.first(where: { $0.folderID == Self.sharedID && $0.relPath == rel }) {
                return Toaster.shared.show(tr("Звук из видео добавлен"), action: tr("Распознать песню")) { Task { await SongFinder.find(t.id, self) } }
            }
            if urls.count == 1, SharedFiles.isVideo(urls[0]), failed == 1 { return toast(tr("Не удалось достать звук из этого видео")) }
            if stay.isEmpty { report(added: added, duplicates: same, failed: failed) }
        }
        if !stay.isEmpty {
            while refreshing || importing { try? await Task.sleep(for: .milliseconds(300)) }
            await add(urls: stay)
        }
    }

    private func report(added: Int, duplicates: Int, failed: Int, cut: Int = 0) {
        var parts = [tr("Добавлено: ") + plural(added, tr("песня"), tr("песни"), tr("песен"))]
        if duplicates > 0 { parts.append(tr("уже в списке: {}", "\(duplicates)")) }
        if failed > 0 { parts.append(tr("не удалось: {}", "\(failed)")) }
        if cut > 0 { parts.append(tr("разбито по .cue: {}", "\(cut)")) }
        toast(parts.joined(separator: ", "))
    }

    /// A song removed earlier is sent again: it comes back.
    func unhideReceived(_ rel: String) {
        hidden.remove(Self.hiddenKey(Self.wifiID, rel))
    }

    private func folderURL(_ folder: FolderRef, stale: inout Bool) -> URL? {
        if let own = Self.ownFolder(folder.id) { return own }
        return try? URL(resolvingBookmarkData: folder.bookmark, options: [], relativeTo: nil, bookmarkDataIsStale: &stale)
    }

    private static func hiddenKey(_ folder: UUID, _ rel: String) -> String { folder.uuidString + "/" + rel }

    // MARK: - Corrections by hand (only in the player, the file is not changed)

    func edit(_ id: UUID, title: String, artist: String, album: String, trackNo: Int? = nil, genre: String? = nil) {
        update(id) {
            $0.title = title
            $0.artist = artist
            $0.album = album
            $0.trackNo = trackNo
            $0.genre = genre
            $0.edited = true
        }
        toast(tr("Сохранено"))
    }

    func restoreTags(_ id: UUID) async {
        guard let t = track(id), let access = open(t) else {
            toast(tr("Файл не открывается"))
            return
        }
        let meta = await MetadataReader.read(url: access.url)
        update(id) {
            $0.edited = false
            self.apply(meta, to: &$0)
        }
        toast(tr("Возвращено из файла"))
    }

    private func remember(folder url: URL) -> FolderRef? {
        let path = url.resolvingSymlinksInPath().path
        if let known = folders.first(where: { $0.path == path }) { return known }
        guard let bookmark = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) else { return nil }
        let ref = FolderRef(id: UUID(), bookmark: bookmark, path: path, name: url.lastPathComponent)
        folders.append(ref)
        return ref
    }

    /// A partial listing can add songs, but cannot tell us which files were deleted.
    private nonisolated static func scan(_ root: URL) -> (files: [(url: URL, rel: String)], complete: Bool) {
        // a folder that is not there at all was deleted (say, in «Files»): it is empty, not unreadable
        if !FileManager.default.fileExists(atPath: root.path) { return ([], true) }
        let base = root.resolvingSymlinksInPath().path
        var complete = true
        guard let e = FileManager.default.enumerator(
            at: root, includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants],
            errorHandler: { _, _ in
                complete = false
                return true
            }
        ) else { return ([], false) }
        var out: [(url: URL, rel: String)] = []
        while let u = e.nextObject() as? URL {
            let ext = u.pathExtension.lowercased()
            guard audioExtensions.contains(ext) || ext == "lrc" || ext == "cue" else { continue }
            let p = u.resolvingSymlinksInPath().path
            guard p.hasPrefix(base + "/") else { continue }
            out.append((u, String(p.dropFirst(base.count + 1))))
        }
        return (out.sorted { $0.rel.localizedStandardCompare($1.rel) == .orderedAscending }, complete)
    }

    private nonisolated static func readText(_ url: URL) -> String? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return String(data: data, encoding: .utf8) ?? String(data: data, encoding: .windowsCP1251)
    }

    // MARK: - Opening

    /// Opens the song's bookmark (or its folder's). Refreshes it if iOS says it is out of date.
    func open(_ track: Track) -> FileAccess? {
        var stale = false
        if let fid = track.folderID, let rel = track.relPath {
            guard let i = folders.firstIndex(where: { $0.id == fid }),
                  let root = folderURL(folders[i], stale: &stale) else { return nil }
            let access = FileAccess(url: root.appendingPathComponent(rel), scope: root)
            if stale, let fresh = try? root.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) {
                folders[i].bookmark = fresh
                scheduleSave()
            }
            return access
        }
        guard let url = try? URL(resolvingBookmarkData: track.bookmark, options: [], relativeTo: nil, bookmarkDataIsStale: &stale) else { return nil }
        let access = FileAccess(url: url, scope: url)
        if stale, let fresh = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) {
            update(track.id) {
                $0.bookmark = fresh
                $0.path = url.resolvingSymlinksInPath().path
            }
        }
        return access
    }

    // MARK: - Removing

    /// The files of removed songs wait here while «Undo» is on screen.
    private static let bin = FileManager.default.temporaryDirectory.appendingPathComponent("removed", isDirectory: true)

    /// What was left there when the app was closed: iOS may keep it for weeks, and it takes room.
    private func emptyBin() {
        let old = (try? FileManager.default.contentsOfDirectory(at: Self.bin, includingPropertiesForKeys: nil)) ?? []
        guard !old.isEmpty else { return }
        Task.detached(priority: .utility) { for u in old { try? FileManager.default.removeItem(at: u) } }
    }

    /// Only the entries are removed, the files stay in «Файлы». Undo within 6 seconds.
    func remove(_ ids: Set<UUID>) {
        let removed = tracks.enumerated().filter { ids.contains($0.element.id) }
        guard !removed.isEmpty else { return }
        tracks.removeAll { ids.contains($0.id) }
        let hiddenNow = removed.compactMap { r in r.element.folderID.map { Self.hiddenKey($0, r.element.relPath ?? "") } }
        hidden.formUnion(hiddenNow)
        reindex()
        onRemove?(ids)
        scheduleSave()
        // a song sent over Wi-Fi, given by another app or recorded from the radio takes room inside the player: its file goes too (and comes back with Undo)
        var moved: [(from: URL, to: URL)] = []
        let bin = Self.bin
        let own = Set(removed.compactMap { Self.ownFile($0.element) })
        for from in own where !tracks.contains(where: { Self.ownFile($0) == from }) {
            let to = bin.appendingPathComponent(UUID().uuidString)
            try? FileManager.default.createDirectory(at: bin, withIntermediateDirectories: true)
            if (try? FileManager.default.moveItem(at: from, to: to)) != nil { moved.append((from, to)) }
        }
        let text = removed.count == 1 ? tr("Удалено: «{}»", "\(removed[0].element.title)") : tr("Удалено ") + plural(removed.count, tr("песня"), tr("песни"), tr("песен"))
        Toaster.shared.show(text, action: tr("Отменить")) { [weak self] in
            guard let self else { return }
            for (i, t) in removed { self.tracks.insert(t, at: min(i, self.tracks.count)) }
            for m in moved { try? FileManager.default.moveItem(at: m.to, to: m.from) }
            self.hidden.subtract(hiddenNow)
            self.reindex()
            self.onAdd?(removed.map(\.element.id))
            self.scheduleSave()
            toast(tr("Возвращено"))
        }
        // «Undo» is long gone from the screen by then; after it the files are not here anyway
        if !moved.isEmpty {
            let gone = moved.map(\.to)
            Task.detached(priority: .utility) {
                try? await Task.sleep(for: .seconds(20))
                for u in gone { try? FileManager.default.removeItem(at: u) }
            }
        }
    }

    // MARK: - Favourites and playlists

    func isFavourite(_ id: UUID) -> Bool { favourites.contains(id) }

    func toggleFavourite(_ id: UUID) {
        if favourites.remove(id) != nil {
            Haptic.liked(false)
            toast(tr("Убрано из избранного"))
        } else {
            favourites.insert(id)
            Haptic.liked(true)
            toast(tr("Добавлено в избранное"))
        }
        scheduleSave()
    }

    @discardableResult
    func createPlaylist(_ name: String, with ids: [UUID] = []) -> Playlist {
        let p = Playlist(id: UUID(), name: name, keys: ids)
        playlists.append(p)
        scheduleSave()
        toast(ids.isEmpty ? tr("Плейлист создан. Добавляйте песни через «⋯»") : tr("Добавлено в «{}»", "\(name)"))
        return p
    }

    func add(_ id: UUID, to playlist: UUID) {
        guard let i = playlists.firstIndex(where: { $0.id == playlist }) else { return }
        if playlists[i].keys.contains(id) {
            toast(tr("Уже есть в «{}»", "\(playlists[i].name)"))
        } else {
            playlists[i].keys.append(id)
            toast(tr("Добавлено в «{}»", "\(playlists[i].name)"))
            scheduleSave()
        }
    }

    func remove(_ id: UUID, from playlist: UUID) {
        guard let i = playlists.firstIndex(where: { $0.id == playlist }) else { return }
        playlists[i].keys.removeAll { $0 == id }
        scheduleSave()
        toast(tr("Убрано из плейлиста"))
    }

    func rename(_ playlist: UUID, to name: String) {
        guard let i = playlists.firstIndex(where: { $0.id == playlist }) else { return }
        playlists[i].name = name
        scheduleSave()
    }

    /// Playlist files from a computer or another player. The songs they name that are in the player become a playlist
    /// with the file's name; a list brought in again replaces the songs of its playlist. Returns the last playlist made.
    @discardableResult
    func importPlaylists(_ urls: [URL]) -> Playlist? {
        var last: Playlist?
        for url in urls {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            guard let d = try? Data(contentsOf: url), d.count < 20_000_000 else {
                toast(tr("Файл не открывается"))
                continue
            }
            last = importPlaylist(url.deletingPathExtension().lastPathComponent, MusicList.parse(StationList.text(d))) ?? last
        }
        return last
    }

    @discardableResult
    func importPlaylist(_ name: String, _ entries: [MusicList.Entry]) -> Playlist? {
        let found = MusicList.match(entries, in: tracks)
        guard !found.ids.isEmpty else {
            toast(entries.isEmpty ? tr("В этом файле нет песен") : tr("Песен из «{}» нет в плеере. Сначала добавьте их файлы или папку", "\(name)"))
            return nil
        }
        let p: Playlist
        if let i = playlists.firstIndex(where: { $0.name == name }) {
            playlists[i].keys = found.ids
            p = playlists[i]
        } else {
            p = Playlist(id: UUID(), name: name, keys: found.ids)
            playlists.append(p)
        }
        scheduleSave()
        var text = tr("Плейлист «{}»: {}", "\(name)", plural(found.ids.count, tr("песня"), tr("песни"), tr("песен")))
        if found.missing > 0 { text += tr(", не найдено: {}", "\(found.missing)") }
        toast(text)
        return p
    }

    func deletePlaylist(_ id: UUID) {
        playlists.removeAll { $0.id == id }
        scheduleSave()
        toast(tr("Плейлист удалён, песни остались"))
    }

    // MARK: - Covers

    func setCover(_ data: Data, for ids: [UUID]) {
        for id in ids {
            let ok = ArtworkStore.save(data, id: id)
            update(id) {
                $0.hasArtwork = ok
                $0.artOnline = true
                $0.artTried = CoverFinder.version
                $0.artStamp = ($0.artStamp ?? 0) + 1
            }
        }
    }

    func dropCover(_ id: UUID) {
        ArtworkStore.delete(id: id)
        update(id) {
            $0.hasArtwork = false
            $0.artOnline = false
            $0.artTried = CoverFinder.version
        }
        toast(tr("Обложка убрана"))
    }

    // MARK: - Saving

    private func load<T: Decodable>(_ name: String) -> T? {
        guard let data = try? Data(contentsOf: dir.appendingPathComponent(name)) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    /// Files are written one after another, away from the screen's thread: with thousands of songs and their waves
    /// the list is megabytes.
    private static let io = DispatchQueue(label: "volna.library.save", qos: .utility)

    /// False when the file could not be written, for example when the phone is full. The old file stays whole.
    @discardableResult
    nonisolated static func write<T: Encodable>(_ value: T, _ name: String, _ dir: URL) -> Bool {
        guard let data = try? JSONEncoder().encode(value) else { return false }
        return (try? data.write(to: dir.appendingPathComponent(name), options: .atomic)) != nil
    }

    /// A failed save is said once and tried again a little later.
    private func saved(_ failed: Set<String>) {
        unsaved.formUnion(failed)
        if failed.isEmpty { saveWarned = false; return }
        if !saveWarned {
            saveWarned = true
            toast(tr("Не получилось сохранить изменения. Возможно, на iPhone мало места. Попробую ещё раз"))
        }
        guard saveTask == nil else { return }
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(30))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    private func scheduleSave() {
        guard saveTask == nil else { return }
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return } // saved already
            self?.saveNow()
        }
    }

    /// `wait` when the app goes to the background: the files must be written before iOS may stop it.
    func saveNow(wait: Bool = false) {
        saveTask?.cancel()
        saveTask = nil
        let names = unsaved
        unsaved = []
        guard !names.isEmpty else {
            if wait { Self.io.sync {} } // what was sent to be written before
            return
        }
        let dir = dir, t = tracks, f = favourites, p = playlists, fo = folders, h = hidden, w = waiting
        /// The names of the files that could not be written; each one is tried even when one before it failed.
        let job: @Sendable () -> Set<String> = {
            names.filter { name in
                switch name {
                case "library.json": !Self.write(t, name, dir)
                case "favourites.json": !Self.write(f, name, dir)
                case "playlists.json": !Self.write(p, name, dir)
                case "folders.json": !Self.write(fo, name, dir)
                case "hidden.json": !Self.write(h, name, dir)
                default: !Self.write(w, name, dir)
                }
            }
        }
        if wait {
            saved(Self.io.sync(execute: job))
        } else {
            Self.io.async { [weak self] in
                let failed = job()
                Task { @MainActor in self?.saved(failed) }
            }
        }
    }
}
