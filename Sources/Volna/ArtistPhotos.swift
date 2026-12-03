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

    private init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        folder = dir.appendingPathComponent("Artists", isDirectory: true)
        list = dir.appendingPathComponent("artists.json")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        tried = (try? JSONDecoder().decode([String: Bool].self, from: Data(contentsOf: list))) ?? [:]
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
                guard let data = await fetch(name) else { continue } // no internet: tried again another time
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

    private struct Answer: Decodable {
        struct Artist: Decodable {
            let name: String
            let picture_xl: String?
            let picture_big: String?
        }
        let data: [Artist]
    }

    /// The picture, empty data when Deezer has no such artist or no photo, nil when it could not be asked.
    private func fetch(_ name: String) async -> Data? {
        #if DEBUG
        if let fake = Self.fake { return fake(name) ?? Data() }
        #endif
        var c = URLComponents(string: "https://api.deezer.com/search/artist")!
        c.queryItems = [URLQueryItem(name: "q", value: name), URLQueryItem(name: "limit", value: "5")]
        guard let url = c.url, let got = try? await URLSession.shared.data(from: url), (got.1 as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        guard let answer = try? JSONDecoder().decode(Answer.self, from: got.0) else { return Data() }
        // the same artist, and a real photo: Deezer's grey placeholder has no picture id in its address
        guard let a = answer.data.first(where: { SongReading.normal($0.name) == Self.key(name) }) ?? answer.data.first(where: { SongReading.sameName($0.name, name) }),
              let link = a.picture_xl ?? a.picture_big, !link.contains("/artist//"), let pic = URL(string: link) else { return Data() }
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
