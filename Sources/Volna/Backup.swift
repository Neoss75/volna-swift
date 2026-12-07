import Foundation

/// One song as the backup remembers it: enough to recognise the file on another phone.
struct BackupSong: Codable, Identifiable, Equatable {
    var id: UUID
    var file: String
    var size: Int?
    var cueStart: Double?
    var duration: Double
    var title: String
    var artist: String
    var album: String
    var edited: Bool?
    var lyrics: Lyrics?
    /// Corrected by hand, with `edited`.
    var trackNo: Int?
    var genre: String?
}

/// Everything of Volna in one small file, without the music itself.
/// Every part is optional: a file from an older or newer build still opens.
struct Backup: Codable {
    static let kind = "volna-backup"

    var kind = Backup.kind
    var version = 1
    var made = Date()
    var app: String?
    /// The settings as their own JSON, so options added later fall back to their defaults.
    var settings: Data?
    var stations: [Station]?
    var headphones: Headphones.Saved?
    var stats: Stats.Data?
    var favourites: [UUID]?
    var playlists: [Playlist]?
    var songs: [BackupSong]?
    /// Songs Shazam recognised on the radio.
    var heard: [HeardSong]?

    init(app: String? = nil, settings: Data? = nil, stations: [Station]? = nil, headphones: Headphones.Saved? = nil, stats: Stats.Data? = nil,
         favourites: [UUID]? = nil, playlists: [Playlist]? = nil, songs: [BackupSong]? = nil) {
        self.app = app
        self.settings = settings
        self.stations = stations
        self.headphones = headphones
        self.stats = stats
        self.favourites = favourites
        self.playlists = playlists
        self.songs = songs
    }

    /// Only the mark of the file is required; a part that cannot be read is skipped, not the whole file.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        kind = try c.decode(String.self, forKey: .kind)
        version = (try? c.decodeIfPresent(Int.self, forKey: .version)) ?? 1
        made = (try? c.decodeIfPresent(Date.self, forKey: .made)) ?? Date()
        app = try? c.decodeIfPresent(String.self, forKey: .app)
        settings = try? c.decodeIfPresent(Data.self, forKey: .settings)
        stations = try? c.decodeIfPresent([Station].self, forKey: .stations)
        headphones = try? c.decodeIfPresent(Headphones.Saved.self, forKey: .headphones)
        stats = try? c.decodeIfPresent(Stats.Data.self, forKey: .stats)
        favourites = try? c.decodeIfPresent([UUID].self, forKey: .favourites)
        playlists = try? c.decodeIfPresent([Playlist].self, forKey: .playlists)
        songs = try? c.decodeIfPresent([BackupSong].self, forKey: .songs)
        heard = try? c.decodeIfPresent([HeardSong].self, forKey: .heard)
    }
}

@MainActor
enum BackupFile {
    enum Failure: Error { case notBackup, unreadable }

    struct Restored {
        /// Songs of the backup found in the player now.
        let found: Int
        let total: Int
    }

    static func make(library: Library, settings: Settings, stations: Stations, headphones: Headphones, stats: Stats) -> Backup {
        stats.flush(keepTicking: true)
        let here = library.tracks.map {
            BackupSong(id: $0.id, file: $0.fileName, size: $0.size, cueStart: $0.cueStart, duration: $0.duration,
                       title: $0.title, artist: $0.artist, album: $0.album, edited: $0.edited, lyrics: LyricsStore.load($0.id),
                       trackNo: $0.edited == true ? $0.trackNo : nil, genre: $0.edited == true ? $0.genre : nil)
        }
        // songs still waiting for their files stay in the next backup too
        let songs = here + library.waiting.filter { w in !here.contains { $0.id == w.id } }
        var b = Backup(app: AppInfo.version, settings: settings.exported, stations: stations.all, headphones: headphones.data, stats: stats.data,
                       favourites: Array(library.favourites), playlists: library.playlists, songs: songs)
        b.heard = HeardSongs.shared.all
        return b
    }

    /// The file goes to a temporary folder; the system window then moves it where the user wants.
    static func write(_ b: Backup) throws -> URL {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        e.dateEncodingStrategy = .iso8601
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("backup", isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent(tr("Волна, копия") + " " + f.string(from: b.made) + ".json")
        try e.encode(b).write(to: url, options: .atomic)
        return url
    }

    static func read(_ url: URL) throws -> Backup {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url) else { throw Failure.unreadable }
        return try decode(data)
    }

    static func decode(_ data: Data) throws -> Backup {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        guard let b = try? d.decode(Backup.self, from: data), b.kind == Backup.kind else { throw Failure.notBackup }
        return b
    }

    /// Settings, stations, headphone profiles and statistics are replaced; favourites, playlists and recognised songs are added.
    @discardableResult
    static func restore(_ b: Backup, library: Library, settings: Settings, stations: Stations, headphones: Headphones, stats: Stats) -> Restored {
        if let s = b.settings { settings.restore(s) }
        if let s = b.stations { stations.replace(s) }
        if let h = b.headphones { headphones.replace(h) }
        if let s = b.stats { stats.replace(s) }
        if let h = b.heard { HeardSongs.shared.merge(h) }
        let songs = b.songs ?? []
        let found = library.restore(favourites: b.favourites ?? [], playlists: b.playlists ?? [], songs: songs)
        return Restored(found: found, total: songs.count)
    }
}
