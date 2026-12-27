import SwiftUI

/// Photos of artists from the Deezer catalogue, for the artists tab. Only the artist's name is sent.
/// A photo is looked for once, when the artist is first shown, and kept on the phone.
@MainActor
final class ArtistPhotos: ObservableObject {
    static let shared = ArtistPhotos()

    /// Grows when a photo arrives, so the rows draw it.
    @Published private(set) var arrived = 0

    /// Artist (as `SongReading.normal`) → was a photo found.
    private var tried: [String: Bool]
    private var queue: [(key: String, name: String)] = []
    private var running = false
    private let cache = NSCache<NSString, UIImage>()
    private let folder: URL
    private let list: URL
    #if DEBUG
    /// The test answers in place of Deezer: name → picture.
    static var fake: ((String) -> Data?)?
    #endif

    /// Grows when the search learns to find more.
    private static let search = 2

    private init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        folder = dir.appendingPathComponent("Artists", isDirectory: true)
        list = dir.appendingPathComponent("artists.json")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let known = (try? JSONDecoder().decode([String: Bool].self, from: Data(contentsOf: list))) ?? [:]
        // the search got better: those not found before are looked for once more
        let old = UserDefaults.standard.integer(forKey: "artistSearch") < Self.search
        tried = old ? known.filter(\.value) : known
        UserDefaults.standard.set(Self.search, forKey: "artistSearch")
        if old { save() }
        cache.countLimit = 60
    }

    private var on: Bool { SiriBridge.settings?.v.artistPhotos ?? false }

    static func key(_ name: String) -> String { SongReading.normal(name) }

    var found: Int { tried.values.filter { $0 }.count }

    func image(_ name: String) -> UIImage? {
        let k = Self.key(name)
        guard !k.isEmpty, tried[k] == true else { return nil }
        if let i = cache.object(forKey: k as NSString) { return i }
        guard let i = UIImage(contentsOfFile: file(k).path) else { return nil }
        cache.setObject(i, forKey: k as NSString)
        return i
    }

    /// The artist is on screen: look for the photo if it was never looked for.
    func want(_ name: String) {
        let k = Self.key(name)
        guard on, !k.isEmpty, tried[k] == nil, !queue.contains(where: { $0.key == k }) else { return }
        queue.append((k, name))
        run()
    }

    /// Everything found is forgotten and will be looked for again.
    func reset() {
        try? FileManager.default.removeItem(at: folder)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        tried = [:]
        cache.removeAllObjects()
        save()
        arrived += 1
    }

    private func run() {
        guard !running else { return }
        running = true
        Task {
            while !queue.isEmpty, on {
                let (k, name) = queue.removeFirst()
                guard let data = await fetch(name) else { // no internet or Deezer is busy: tried again another time
                    try? await Task.sleep(for: .milliseconds(400))
                    continue
                }
                if let small = data.isEmpty ? nil : MetadataReader.downscale(data, limit: 400),
                   (try? small.write(to: file(k), options: .atomic)) != nil {
                    tried[k] = true
                    cache.removeObject(forKey: k as NSString)
                } else {
                    tried[k] = false
                }
                save()
                arrived += 1
                try? await Task.sleep(for: .milliseconds(400))
            }
            queue.removeAll()
            running = false
        }
    }

    struct Artist: Decodable {
        let name: String
        var nb_fan: Int?
        var picture_xl: String?
        var picture_big: String?

        /// Deezer's grey placeholder has no picture id in its address.
        var photo: URL? { (picture_xl ?? picture_big).flatMap { $0.contains("/artist//") ? nil : URL(string: $0) } }
    }

    private struct Answer: Decodable { let data: [Artist] }

    /// How surely `a` is the artist called `name`: 0 is the same spelling, 3 a letter or two apart, nil someone else or no photo.
    /// Other spellings need listeners: a namesake nobody knows is likelier to be a stranger.
    static func rank(_ a: Artist, _ name: String) -> Int? {
        guard a.photo != nil else { return nil }
        let key = SongReading.normal(name), fans = a.nb_fan ?? 0
        if SongReading.normal(a.name) == key { return 0 }
        guard key.count > 2, fans >= 100 else { return nil }
        if SongReading.latin(a.name) == SongReading.latin(name) { return 1 }
        if SongReading.folded(a.name) == SongReading.folded(name) { return 2 }
        guard fans >= 1000, min(SongReading.latin(a.name).count, SongReading.latin(name).count) >= 6 else { return nil }
        return SongReading.sameName(a.name, name) ? 3 : nil
    }

    static func best(_ list: [Artist], _ name: String) -> (artist: Artist, rank: Int)? {
        list.compactMap { a in rank(a, name).map { (artist: a, rank: $0) } }
            .enumerated().min { ($0.element.rank, $0.offset) < ($1.element.rank, $1.offset) }?.element
    }

    /// The name to ask for in Latin letters, nil when it already is: «Монатик» → "monatik".
    static func latinQuery(_ name: String) -> String? {
        let l = SongReading.latin(name)
        return l == SongReading.normal(name) ? nil : l.replacingOccurrences(of: "dzh", with: "j")
    }

    /// Nil when Deezer could not be asked or said it is busy.
    private func ask(_ q: String) async -> [Artist]? {
        var c = URLComponents(string: "https://api.deezer.com/search/artist")!
        c.queryItems = [URLQueryItem(name: "q", value: q), URLQueryItem(name: "limit", value: "10")]
        guard let url = c.url, let got = try? await URLSession.shared.data(from: url), (got.1 as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return (try? JSONDecoder().decode(Answer.self, from: got.0))?.data
    }

    /// The picture, empty data when Deezer has no such artist or no photo, nil when it could not be asked.
    private func fetch(_ name: String) async -> Data? {
        #if DEBUG
        if let fake = Self.fake { return fake(name) ?? Data() }
        #endif
        guard let list = await ask(name) else { return nil }
        var found = Self.best(list, name)
        // Deezer doesn't look for a Cyrillic name among Latin ones by itself
        if (found?.rank ?? 3) == 3, let q = Self.latinQuery(name) {
            guard let more = await ask(q) else { return nil }
            if let b = Self.best(more, name), b.rank < (found?.rank ?? 4) { found = b }
        }
        guard let pic = found?.artist.photo else { return Data() }
        guard let img = try? await URLSession.shared.data(from: pic), (img.1 as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return img.0
    }

    private func file(_ k: String) -> URL {
        // a short stable name for any spelling
        let h = k.unicodeScalars.reduce(UInt64(14695981039346656037)) { ($0 ^ UInt64($1.value)) &* 1099511628211 }
        return folder.appendingPathComponent(String(h, radix: 16) + ".jpg")
    }

    private func save() {
        if let d = try? JSONEncoder().encode(tried) { try? d.write(to: list, options: .atomic) }
    }
}

/// The artist's photo when there is one, otherwise the cover of their first song.
struct ArtistPhoto: View {
    let name: String
    let cover: Track?
    var corner: CGFloat = 23
    var letter: CGFloat = 16
    @ObservedObject private var photos = ArtistPhotos.shared

    var body: some View {
        Group {
            if let i = photos.image(name) {
                Color.clear.overlay { Image(uiImage: i).resizable().scaledToFill() }
                    .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            } else {
                CoverView(track: cover, corner: corner, letter: letter, thumbnail: true)
            }
        }
        .onAppear { photos.want(name) }
    }
}
