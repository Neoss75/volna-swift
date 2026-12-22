import AVFoundation
import ShazamKit

/// "What is this song?" for a station that does not say: about 12 seconds of what is heard are turned into
/// a Shazam signature (a fingerprint, not the sound itself) and sent to Apple. Only with a tap on the button.
@MainActor
final class SongRecognizer: ObservableObject {
    enum State: Equatable { case idle, listening, notFound, failed, offline }

    @Published private(set) var state = State.idle
    private var job: Task<Void, Never>?
    private var listening: Listener?
    /// The number of Shazam's error, shown to the user to tell what went wrong.
    private var detail = ""

    /// How long the station is listened to, and how much of it goes into the signature: Shazam takes 3 to about 12 seconds.
    static let seconds = 11.0
    static let signatureSeconds = 9.0

    #if DEBUG
    /// Screenshots and the self-test: this answer instead of Apple's.
    static var fake: (artist: String, title: String)?
    #endif

    /// `station`: its name, for the list of recognised songs.
    func recognize(_ radio: Radio, station: String? = nil) {
        guard state != .listening else { return }
        #if DEBUG
        if let f = Self.fake {
            radio.heard(artist: f.artist, title: f.title)
            HeardSongs.shared.add(HeardSong(artist: f.artist, title: f.title, station: station))
            state = .idle
            return
        }
        #endif
        guard let node = radio.playingNode else { return }
        let l = Listener()
        l.install(on: node)
        listening = l
        state = .listening
        job = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.seconds))
            l.remove()
            guard let self, !Task.isCancelled else { return }
            self.listening = nil
            guard let signature = l.signature() else { return self.finish(.notFound) }
            let answer = await SHSession().result(from: signature)
            // another station by now: the song is not from there
            guard !Task.isCancelled else { return }
            switch answer {
            case .match(let m):
                guard let item = m.mediaItems.first, let title = item.title, !title.isEmpty else { return self.finish(.notFound) }
                radio.heard(artist: item.artist ?? "", title: title)
                HeardSongs.shared.add(HeardSong(artist: item.artist ?? "", title: title, station: station,
                                                appleMusic: item.appleMusicURL?.absoluteString, shazam: item.webURL?.absoluteString))
                self.finish(.idle)
            case .noMatch:
                self.finish(.notFound)
            case .error(let error, _):
                let e = error as NSError
                if e.domain == NSURLErrorDomain { return self.finish(.offline) }
                self.detail = "\(e.code)"
                self.finish(.failed)
            }
        }
    }

    /// The station changed or stopped.
    func cancel() {
        job?.cancel()
        job = nil
        listening?.remove()
        listening = nil
        state = .idle
    }

    private func finish(_ s: State) {
        job = nil
        state = s
        switch s {
        case .notFound: toast(tr("Песня не распознана"))
        case .offline: toast(tr("Не удалось распознать: нет связи"))
        case .failed: toast(tr("Shazam не ответил (ошибка {})", detail))
        default: break
        }
        // the message under the button goes away by itself
        if s != .idle {
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(4))
                if self?.state == s { self?.state = .idle }
            }
        }
    }
}

/// Collects the sound of the station's deck on the audio thread, as a mono 44.1 kHz signature.
private final class Listener: @unchecked Sendable {
    private let lock = NSLock()
    private let generator = SHSignatureGenerator()
    private let target = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
    private var converter: AVAudioConverter?
    private var collected = 0.0
    private weak var node: AVAudioNode?

    func install(on node: AVAudioNode) {
        self.node = node
        node.installTap(onBus: 0, bufferSize: 8192, format: nil) { [weak self] b, _ in self?.add(b) }
    }

    func remove() {
        node?.removeTap(onBus: 0)
        node = nil
    }

    private func add(_ b: AVAudioPCMBuffer) {
        lock.lock()
        defer { lock.unlock() }
        guard collected < SongRecognizer.signatureSeconds, b.frameLength > 0 else { return }
        if converter?.inputFormat != b.format { converter = AVAudioConverter(from: b.format, to: target) }
        guard let c = converter else { return }
        let capacity = AVAudioFrameCount(Double(b.frameLength) * target.sampleRate / b.format.sampleRate) + 256
        guard let out = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: capacity) else { return }
        var given = false
        var error: NSError?
        c.convert(to: out, error: &error) { _, status in
            if given {
                status.pointee = .noDataNow
                return nil
            }
            given = true
            status.pointee = .haveData
            return b
        }
        guard error == nil, out.frameLength > 0, (try? generator.append(out, at: nil)) != nil else { return }
        collected += Double(out.frameLength) / target.sampleRate
    }

    /// Nothing when too little was heard (the station was silent or paused).
    func signature() -> SHSignature? {
        lock.lock()
        defer { lock.unlock() }
        return collected >= 3 ? generator.signature() : nil
    }
}

/// One song Shazam recognised on the radio.
struct HeardSong: Codable, Identifiable, Equatable {
    var id = UUID()
    var artist: String
    var title: String
    /// The station it played on.
    var station: String?
    var date = Date()
    /// The song in Apple Music, or its page on shazam.com.
    var appleMusic: String?
    var shazam: String?

    /// Where a tap takes: Apple Music, Shazam, or a search in Apple Music.
    var link: URL? {
        if let s = appleMusic ?? shazam, let u = URL(string: s) { return u }
        var c = URLComponents(string: "https://music.apple.com/search")
        c?.queryItems = [URLQueryItem(name: "term", value: [artist, title].filter { !$0.isEmpty }.joined(separator: " "))]
        return c?.url
    }
}

/// The songs recognised on the radio, newest first, kept on the phone.
@MainActor
final class HeardSongs: ObservableObject {
    static let shared = HeardSongs()
    static let limit = 500

    @Published private(set) var all: [HeardSong] = []
    private let file: URL

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        file = dir.appendingPathComponent("heard.json")
        if let data = try? Data(contentsOf: file), let list = try? Self.decoder.decode([HeardSong].self, from: data) { all = list }
    }

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()

    /// The same song again within an hour is not added twice: tapped twice, or the station repeats it.
    func add(_ s: HeardSong) {
        if let last = all.first(where: { SongReading.normal($0.artist) == SongReading.normal(s.artist) && SongReading.normal($0.title) == SongReading.normal(s.title) }),
           s.date.timeIntervalSince(last.date) < 3600 { return }
        all.insert(s, at: 0)
        if all.count > Self.limit { all.removeLast(all.count - Self.limit) }
        save()
    }

    func remove(_ ids: Set<UUID>) {
        all.removeAll { ids.contains($0.id) }
        save()
    }

    func clear() {
        all = []
        save()
    }

    /// From a backup: the songs not here yet are added, the newest first.
    func merge(_ list: [HeardSong]) {
        let have = Set(all.map(\.id))
        all = (all + list.filter { !have.contains($0.id) }).sorted { $0.date > $1.date }
        if all.count > Self.limit { all.removeLast(all.count - Self.limit) }
        save()
    }

    private func save() {
        let list = all, file = file
        DispatchQueue.global(qos: .utility).async {
            let e = JSONEncoder()
            e.dateEncodingStrategy = .iso8601
            if let data = try? e.encode(list) { try? data.write(to: file, options: .atomic) }
        }
    }
}
