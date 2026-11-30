import UIKit

/// The cover and the lyrics of the song a station is playing now. Off by default: only with the switch on
/// are the artist and the title sent to iTunes, and to lrclib.net only while the lyrics are open.
@MainActor
final class RadioExtras: ObservableObject {
    /// What the lyrics view shows.
    enum State: Equatable {
        /// The switch is off.
        case off
        /// The station does not say what is playing, or says only the title.
        case unknown
        /// A song is known; its lyrics are looked for only when they are opened.
        case ready
        case searching
        case done
        /// No internet: tried again when the lyrics are opened next time.
        case failed
    }

    @Published private(set) var state = State.off
    @Published private(set) var cover: UIImage?
    @Published private(set) var lyrics: String?
    /// The song the cover and the lyrics belong to.
    @Published private(set) var song: (artist: String, title: String)?
    var onChange: (() -> Void)?

    private let covers: CoverFinder
    private let settings: Settings
    private var key = ""
    private var coverTask: Task<Void, Never>?
    private var lyricsTask: Task<Void, Never>?
    /// The lyrics view is on screen.
    private var lyricsWanted = false
    /// Found or surely missing (nil inside), per song.
    private var coverMemo: [String: UIImage?] = [:]
    private var lyricsMemo: [String: String?] = [:]
    private var order: [String] = []

    #if DEBUG
    /// Screenshots in the cloud: these instead of the internet.
    static var fake: (UIImage?, String?)?
    /// How many times lrclib.net was asked, for the self-test.
    private(set) var lyricsAsked = 0
    #endif

    init(covers: CoverFinder, settings: Settings) {
        self.covers = covers
        self.settings = settings
    }

    /// Called with every change of what the player shows; nil when the radio is off.
    func update(_ now: (artist: String, title: String)?) {
        guard settings.v.radioExtras else { return reset(.off) }
        guard let now, !now.artist.isEmpty, !now.title.isEmpty, !Self.isNotSong(now) else { return reset(.unknown) }
        let k = SongReading.normal(now.artist) + "|" + SongReading.normal(now.title)
        guard k != key else { return }
        key = k
        song = now
        let had = cover != nil
        cover = nil
        lyrics = nil
        state = .ready
        coverTask?.cancel()
        lyricsTask?.cancel()
        lyricsTask = nil
        if let c = coverMemo[k] {
            cover = c
            if had || c != nil { onChange?() }
        } else {
            if had { onChange?() }
            coverTask = Task { [weak self] in
                // stations sometimes send the name twice in a row with a small fix: wait a moment first
                try? await Task.sleep(for: .seconds(1.5))
                guard !Task.isCancelled, let self else { return }
                await self.findCover(now, k)
            }
        }
        lookLyrics(wait: true)
    }

    /// The lyrics view opened or closed: lyrics are searched only while it is open.
    func lyricsShown(_ on: Bool) {
        lyricsWanted = on
        if on { lookLyrics(wait: false) }
    }

    private func lookLyrics(wait: Bool) {
        guard lyricsWanted, !key.isEmpty, let now = song, lyricsTask == nil else { return }
        let k = key
        if let l = lyricsMemo[k] {
            lyrics = l
            state = .done
            return
        }
        state = .searching
        lyricsTask = Task { [weak self] in
            if wait { try? await Task.sleep(for: .seconds(1.5)) }
            guard !Task.isCancelled, let self else { return }
            await self.findLyrics(now, k)
        }
    }

    private static func track(_ now: (artist: String, title: String)) -> Track {
        Track(id: UUID(), bookmark: Data(), path: "", title: now.title, artist: now.artist, album: "", duration: 0, hasArtwork: false)
    }

    private func findLyrics(_ now: (artist: String, title: String), _ k: String) async {
        var words: String?
        var failed = false
        #if DEBUG
        lyricsAsked += 1
        if let fake = Self.fake {
            words = fake.1.map(Self.plain)
        } else {
            do { words = try await LyricsSearch.find(Self.track(now)).map { Self.plain($0.text) } } catch { failed = true }
        }
        #else
        do { words = try await LyricsSearch.find(Self.track(now)).map { Self.plain($0.text) } } catch { failed = true }
        #endif
        guard key == k, !Task.isCancelled else { return }
        lyricsTask = nil
        if failed { state = .failed; return }
        remember(k)
        lyricsMemo[k] = .some(words)
        lyrics = words
        state = .done
    }

    private func findCover(_ now: (artist: String, title: String), _ k: String) async {
        var image: UIImage?
        #if DEBUG
        if let fake = Self.fake {
            image = fake.0
        } else {
            guard let found = await Self.downloadCover(now, covers) else { return }
            image = found
        }
        #else
        // no internet: not remembered, the next time the same song comes it is tried again
        guard let found = await Self.downloadCover(now, covers) else { return }
        image = found
        #endif
        guard key == k, !Task.isCancelled else { return }
        remember(k)
        coverMemo[k] = .some(image)
        cover = image
        if image != nil { onChange?() }
    }

    /// nil when the internet failed; (nil) when no sure cover was found.
    private static func downloadCover(_ now: (artist: String, title: String), _ covers: CoverFinder) async -> (UIImage?)? {
        do {
            guard let best = try await covers.candidates(track(now), thorough: false).first(where: \.sure), let url = best.url(600) else { return .some(nil) }
            let (raw, response) = try await URLSession.shared.data(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200, let data = MetadataReader.downscale(raw) else { return .some(nil) }
            return .some(UIImage(data: data))
        } catch {
            return nil
        }
    }

    /// Keeps the last 40 songs.
    private func remember(_ k: String) {
        guard !order.contains(k) else { return }
        order.append(k)
        if order.count > 40 {
            let old = order.removeFirst()
            coverMemo[old] = nil
            lyricsMemo[old] = nil
        }
    }

    private func reset(_ s: State) {
        guard state != s || !key.isEmpty else { return }
        coverTask?.cancel()
        lyricsTask?.cancel()
        lyricsTask = nil
        let had = cover != nil
        key = ""
        song = nil
        cover = nil
        lyrics = nil
        state = s
        if had { onChange?() }
    }

    /// The radio cannot follow the timing of the lines: when the song began is not known.
    static func plain(_ text: String) -> String {
        LyricsParser.plain(text.replacingOccurrences(of: #"\[\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?\]"#, with: "", options: .regularExpression))
            .components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: "\n")
    }

    /// News, jingles and ads: not worth a search.
    static func isNotSong(_ s: (artist: String, title: String)) -> Bool {
        let all = (s.artist + " " + s.title).lowercased()
        return ["реклама", "реклами", "новости", "новини", "advert", "commercial", "jingle", "джингл"].contains { all.contains($0) }
    }
}
