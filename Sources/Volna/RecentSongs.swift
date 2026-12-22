import AVFoundation
import ShazamKit

/// The last minutes of the station as they were heard: mono 16 kHz, in memory only, never written anywhere.
/// The sound comes in ahead of the speaker (the store), so «heard» ends `delay` seconds before the newest sound.
final class RadioTail: @unchecked Sendable {
    static let rate = 16000.0
    /// Enough for a minute and a half heard plus a full store.
    static let capacity = 180.0

    private let lock = NSLock()
    private let queue = DispatchQueue(label: "volna.radio.tail", qos: .utility)
    private let target = AVAudioFormat(standardFormatWithSampleRate: RadioTail.rate, channels: 1)!
    private var converter: AVAudioConverter?
    /// About 6 MB, so only while the radio plays.
    private var ring: [Int16] = []
    private static let size = Int(capacity * rate)
    /// Samples written since the start: the newest one is at `written - 1`.
    private var written = 0

    func feed(_ b: AVAudioPCMBuffer) {
        queue.async { [weak self] in self?.add(b) }
    }

    func reset() {
        queue.async { [weak self] in
            guard let self else { return }
            lock.withLock {
                self.written = 0
                self.ring = []
            }
            converter = nil
        }
    }

    /// Waits until what was fed is in (for the self-test).
    func settle() { queue.sync {} }

    /// Seconds kept that have already been heard.
    func heard(delay: Double) -> Double {
        lock.withLock { max(0, Double(min(written, ring.count)) / Self.rate - delay) }
    }

    /// `length` seconds of what was heard, ending `ago` seconds before now; nil if that is no longer (or not yet) kept.
    func window(ago: Double, length: Double, delay: Double) -> AVAudioPCMBuffer? {
        lock.withLock {
            let end = written - Int((delay + ago) * Self.rate), count = Int(length * Self.rate)
            let start = end - count
            guard count > 0, start >= 0, start >= written - ring.count, end <= written,
                  let b = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: AVAudioFrameCount(count)), let out = b.floatChannelData?[0]
            else { return nil }
            for i in 0..<count { out[i] = Float(ring[(start + i) % ring.count]) / 32767 }
            b.frameLength = AVAudioFrameCount(count)
            return b
        }
    }

    private func add(_ b: AVAudioPCMBuffer) {
        guard b.frameLength > 0 else { return }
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
        guard error == nil, out.frameLength > 0, let samples = out.floatChannelData?[0] else { return }
        lock.withLock {
            if ring.isEmpty { ring = [Int16](repeating: 0, count: Self.size) }
            for i in 0..<Int(out.frameLength) {
                ring[written % ring.count] = Int16(max(-1, min(1, samples[i])) * 32767)
                written += 1
            }
        }
    }
}

/// One song from the last minutes, with how long ago it played.
struct RecentSong: Identifiable, Equatable {
    var id: UUID { song.id }
    let song: HeardSong
    /// Seconds before now; 0 = playing now.
    let ago: Double
    /// Named by the station itself, not found by Shazam.
    var fromStation = false
}

/// The answer to «What was that song?».
struct RecentAnswer: Identifiable {
    let id = UUID()
    let songs: [RecentSong]
}

/// «What was just playing?»: the station's own titles of the last minutes, or else Shazam on the sound kept in memory.
@MainActor
final class RecentSongs: ObservableObject {
    @Published private(set) var looking = false
    @Published var answer: RecentAnswer?

    /// The pieces Shazam is asked about: seconds back from now, each `length` long; the newest first.
    static let offsets: [Double] = [0, 25, 50, 75]
    static let length = 10.0
    /// The station's titles are shown for this long.
    static let titlesFor = 300.0

    #if DEBUG
    /// Screenshots and the self-test: these answers instead of Apple's, newest first.
    static var fake: [(artist: String, title: String, ago: Double)]?
    #endif

    func find(_ radio: Radio, station: String) {
        guard !looking else { return }
        #if DEBUG
        if let f = Self.fake {
            show(f.map { RecentSong(song: HeardSong(artist: $0.artist, title: $0.title, station: station), ago: $0.ago) }, station: station)
            return
        }
        #endif
        let told = Self.fromTitles(radio.titleLog, station: station)
        if !told.isEmpty { return answer = RecentAnswer(songs: told) }
        let delay = radio.stored, tail = radio.tail
        let pieces = Self.offsets.compactMap { ago in tail.window(ago: ago, length: Self.length, delay: delay).map { (ago, $0) } }
        guard !pieces.isEmpty else { return toast(tr("Пока нечего искать: эфир идёт меньше десяти секунд")) }
        looking = true
        Task { [weak self] in
            var found: [RecentSong] = []
            var offline = false
            for (ago, buffer) in pieces {
                let generator = SHSignatureGenerator()
                guard (try? generator.append(buffer, at: nil)) != nil else { continue }
                switch await SHSession().result(from: generator.signature()) {
                case .match(let m):
                    guard let item = m.mediaItems.first, let title = item.title, !title.isEmpty else { continue }
                    found.append(RecentSong(song: HeardSong(artist: item.artist ?? "", title: title, station: station,
                                                            appleMusic: item.appleMusicURL?.absoluteString, shazam: item.webURL?.absoluteString), ago: ago))
                case .noMatch: continue
                case .error(let error, _):
                    if (error as NSError).domain == NSURLErrorDomain { offline = true }
                }
                if offline { break }
            }
            guard let self else { return }
            looking = false
            if offline, found.isEmpty { return toast(tr("Не удалось распознать: нет связи")) }
            guard !found.isEmpty else { return toast(tr("Не удалось узнать песни последних полутора минут")) }
            show(found, station: station)
        }
    }

    /// The same song heard in several pieces is shown once, at its newest place; each goes to the recognised list.
    private func show(_ songs: [RecentSong], station: String) {
        let list = Self.distinct(songs)
        for s in list.reversed() { HeardSongs.shared.add(s.song) }
        answer = RecentAnswer(songs: list)
    }

    nonisolated static func distinct(_ songs: [RecentSong]) -> [RecentSong] {
        var seen = Set<String>(), out: [RecentSong] = []
        for s in songs.sorted(by: { $0.ago < $1.ago }) {
            let key = SongReading.normal(s.song.artist) + "\u{1}" + SongReading.normal(s.song.title)
            if seen.insert(key).inserted { out.append(s) }
        }
        return out
    }

    /// The station's titles of the last minutes, newest first.
    nonisolated static func fromTitles(_ log: [(title: String, at: Date)], station: String, now: Date = Date()) -> [RecentSong] {
        let songs = log.filter { now.timeIntervalSince($0.at) < titlesFor && !$0.title.isEmpty }
            .sorted { $0.at > $1.at }
            .map { t -> RecentSong in
                let parts = SongReading.splitDash(t.title)
                let artist = parts.map { $0.0.trimmingCharacters(in: .whitespaces) } ?? ""
                let title = parts.map { $0.1.trimmingCharacters(in: .whitespaces) } ?? t.title
                return RecentSong(song: HeardSong(artist: artist, title: title, station: station, date: t.at),
                                  ago: max(0, now.timeIntervalSince(t.at)), fromStation: true)
            }
        return distinct(songs)
    }

    /// «now», «a minute ago», «2 minutes ago».
    static func when(_ ago: Double) -> String {
        if ago < 20 { return tr("сейчас") }
        if ago < 55 { return tr("{} с назад", "\(Int(ago))") }
        return tr("≈ {} мин назад", "\(max(1, Int((ago / 60).rounded())))")
    }
}
