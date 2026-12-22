import AVFoundation
import Foundation
import Network

/// Plays one station through a deck of the player: keeps a store of sound, connects again when the connection is lost.
@MainActor
final class Radio: ObservableObject {
    enum State: Equatable { case idle, connecting, buffering, playing, waiting }

    @Published private(set) var state = State.idle
    @Published private(set) var info = StreamInfo()
    /// What the station says is playing now.
    @Published private(set) var title = ""
    /// Seconds of sound in store, exact. Not published: it changes with every piece of sound, many times a second.
    private(set) var stored: Double = 0
    /// Whole seconds of sound in store, for the screen: it is redrawn only when this changes.
    @Published private(set) var storedSeconds = 0
    /// The song recognised by Shazam when the station itself does not say; forgotten with the next title from
    /// the station, another station, or after `heardFor` seconds (the song is surely over by then).
    @Published private(set) var heardSong: (artist: String, title: String, at: Date)?
    static let heardFor = 360.0
    /// "What is this song?", see `SongRecognizer`.
    let recognizer = SongRecognizer()
    /// Writes the station into files while it is on.
    let recorder = RadioRecorder()
    /// The last minutes heard, for «What was just playing?», see `RecentSongs`.
    let tail = RadioTail()
    let recent = RecentSongs()
    /// What the station said was playing, and when, newest last; a few minutes' worth.
    private(set) var titleLog: [(title: String, at: Date)] = []

    var onInfo: ((Double) -> Void)?
    var onFacts: ((StationFacts) -> Void)?
    var onTitle: (() -> Void)?
    var onEnd: ((String?) -> Void)?

    private let graph: AudioGraph
    private var deck: Deck?
    private var reader: SoundSource?
    /// The link turned out to be a broadcast in pieces.
    private var pieces = false
    private var link: URL?
    private var format: AVAudioFormat?
    private var hops = 0
    private var lostSince: Date?
    private var tries = 0
    private var retry: Task<Void, Never>?
    private var finished = false
    /// More than a minute of sound is in store already.
    private var held = false
    /// Grows after every stop caused by a slow network.
    private var need = 2.0
    /// How much the user wants in store before the sound starts.
    var reserve = 2.0 { didSet { if reserve != oldValue { reserveChanged() } } }
    /// What is being waited for now.
    var target: Double { need }
    private let monitor = NWPathMonitor()
    private var online = true
    /// Wi-Fi or the mobile network, whichever the connection was made through.
    private var way: NWInterface.InterfaceType?
    private var lastSound = Date()
    private var ramp: Task<Void, Never>?
    /// Where the volume is going to.
    private(set) var goal: Float = 1

    static let giveUp = 150.0

    init(graph: AudioGraph) {
        self.graph = graph
        monitor.pathUpdateHandler = { [weak self] path in
            let ok = path.status == .satisfied, ways = path.availableInterfaces.map(\.type)
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.network(ok, ways) } }
        }
        monitor.start(queue: .global(qos: .utility))
    }

    var artistAndSong: (artist: String, title: String)? {
        if title.isEmpty, let h = heardSong, Date().timeIntervalSince(h.at) < Self.heardFor { return (h.artist, h.title) }
        guard !title.isEmpty else { return nil }
        guard let (a, t) = SongReading.splitDash(title) else { return ("", title) }
        return (a.trimmingCharacters(in: .whitespaces), t.trimmingCharacters(in: .whitespaces))
    }

    /// The deck's player while the station plays: what the recogniser listens to.
    var playingNode: AVAudioNode? { state == .playing ? deck?.node : nil }

    /// What Shazam recognised.
    func heard(artist: String, title song: String) {
        heardSong = (artist, song, Date())
        recorder.recognized(artist.isEmpty ? song : artist + " - " + song)
        onTitle?()
    }

    /// The engine must be running.
    func start(_ url: URL, on deck: Deck) {
        stop()
        self.deck = deck
        link = url
        info = StreamInfo()
        title = ""
        hops = 0
        pieces = false
        tries = 0
        need = reserve
        lostSince = Date()
        state = .connecting
        connect(url)
    }

    func stop() {
        recorder.stop()
        recognizer.cancel()
        tail.reset()
        titleLog = []
        heardSong = nil
        retry?.cancel()
        retry = nil
        reader?.stop()
        reader = nil
        ramp?.cancel()
        ramp = nil
        goal = 1
        deck?.unload()
        deck?.fade = 1
        deck = nil
        format = nil
        finished = false
        held = false
        stored = 0
        storedSeconds = 0
        state = .idle
    }

    private func connect(_ url: URL) {
        retry?.cancel()
        retry = nil
        reader?.stop()
        let take: @MainActor (StreamReader.Event) -> Void = { [weak self] in self?.handle($0) }
        let r: SoundSource
        if pieces || StationList.isHLS(url.absoluteString) {
            r = HLSReader(url, reserve: reserve, onEvent: take)
        } else {
            r = StreamReader(url, onEvent: take)
        }
        reader = r
        lastSound = Date()
        r.start()
    }

    private func handle(_ e: StreamReader.Event) {
        guard let deck else { return }
        switch e {
        case .info(let i):
            info = i
            guard let f = AVAudioFormat(standardFormatWithSampleRate: i.rate, channels: AVAudioChannelCount(max(1, i.channels))) else { return }
            if f != format {
                format = f
                onInfo?(i.rate)
                graph.openStream(f, into: deck)
                if state == .playing { state = .buffering }
                deck.fade = 0
            }
            onFacts?(i.facts)
        case .sound(let b):
            lostSince = nil
            tries = 0
            lastSound = Date()
            deck.feed(b)
            recorder.feed(b)
            tail.feed(b)
            tick()
        case .title(let raw):
            let t = Self.entities(raw)
            guard t != title else { return }
            title = t
            if !t.isEmpty {
                heardSong = nil
                recorder.titled(t)
                titleLog.append((t, Date()))
                titleLog.removeAll { Date().timeIntervalSince($0.at) > RecentSongs.titlesFor }
            }
            onTitle?()
        case .list(let text):
            hops += 1
            if StationList.isStream(text), hops < 4, let link {
                pieces = true
                return connect(link)
            }
            guard hops < 4, let s = StationList.parse(text).stations.first, let url = URL(string: s.url) else { return fail(.notRadio) }
            link = url
            connect(url)
        case .end(nil):
            finished = true // a file on a server: play what is left
            reader?.stop() // or its session would stay in memory
            reader = nil
        case .end(let error?):
            reader?.stop()
            reader = nil
            lost(error)
        }
    }

    private func lost(_ error: StreamError) {
        if error.final { return fail(error) }
        if lostSince == nil { lostSince = Date() }
        // nothing has been heard yet and the network is fine: the address is wrong, no point in trying for long
        let patience = format == nil ? 20 : Self.giveUp
        if Date().timeIntervalSince(lostSince ?? Date()) > patience { return fail(error) }
        if state != .playing { state = .waiting }
        tries += 1
        let delay = min(10, pow(1.7, Double(tries - 1)) * 0.5)
        retry = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled, let self, let link = self.link else { return }
            self.retry = nil
            if self.state == .waiting { self.state = .connecting }
            self.connect(link)
        }
    }

    private func fail(_ error: StreamError) {
        let text = error.text
        stop()
        onEnd?(text)
    }

    /// Back from a tunnel, or from Wi-Fi to the mobile network: do not wait for the next try.
    private func network(_ ok: Bool, _ ways: [NWInterface.InterfaceType]) {
        let before = way
        defer {
            online = ok
            if ok { way = ways.first }
        }
        guard ok, let link else { return }
        // the network the connection went through is gone: its silence would be noticed much later
        let moved = before.map { !ways.contains($0) } ?? false
        guard moved && reader is StreamReader || !online && retry != nil else { return }
        tries = 0
        if state == .waiting { state = .connecting }
        connect(link)
    }

    /// A bigger store is collected at once: a live broadcast does not come faster than it plays, so the sound has to wait.
    private func reserveChanged() {
        need = reserve
        guard state == .playing, !finished, let deck, deck.queued < need - 0.5 else { return }
        state = .buffering
        fade(to: 0, in: 0.15) { [weak self, weak deck] in
            if self?.state == .buffering { deck?.pauseStream() }
        }
    }

    /// No clicks: the sound comes and goes smoothly, in the mixer of the deck.
    private func fade(to level: Float, in seconds: Double, then: (() -> Void)? = nil) {
        ramp?.cancel()
        goal = level
        guard let deck else { return }
        let from = deck.fade, steps = max(1, Int(seconds / 0.02))
        ramp = Task { [weak deck] in
            for i in 1...steps {
                try? await Task.sleep(for: .milliseconds(20))
                if Task.isCancelled { return }
                deck?.fade = from + (level - from) * Float(i) / Float(steps)
            }
            then?()
        }
    }

    func tick() {
        guard let deck, format != nil else { return }
        let have = deck.queued
        // the connection is open, but nothing comes through it
        if reader is StreamReader, !held, have < 4, Date().timeIntervalSince(lastSound) > 5, let link { connect(link) }
        stored = have
        // a little slack, so a store that wavers around half a second does not flip the number back and forth
        if abs(have - Double(storedSeconds)) >= 0.75 { storedSeconds = Int(have.rounded()) }
        if have > 60 { held = true } else if have < 30 { held = false }
        reader?.hold(held)
        switch state {
        case .playing:
            // what is already on the way to the headphones cannot be changed
            let left = have - AVAudioSession.sharedInstance().outputLatency
            if left < 0.5, goal == 1 { fade(to: 0, in: max(0.1, min(0.35, left - 0.1))) }
            if left > 0.9, goal == 0 { fade(to: 1, in: 0.3) }
            guard have < 0.12 else { return }
            if finished {
                stop()
                onEnd?(nil)
                return
            }
            deck.pauseStream()
            need = max(reserve, min(6, need + 1.5))
            state = reader == nil ? .waiting : .buffering
        case .connecting, .buffering, .waiting:
            guard have >= need || finished && have > 0, graph.engine.isRunning else { return }
            deck.fade = 0
            deck.playStream()
            state = .playing
            fade(to: 1, in: 0.35)
        case .idle:
            break
        }
    }

    /// Some stations send their songs as web page text: "&#1053;&#1040;&#1044;" for "НАД", "&amp;" for "&".
    nonisolated static func entities(_ s: String) -> String {
        guard s.contains("&"), s.contains(";") else { return s }
        let named = ["amp": "&", "quot": "\"", "apos": "'", "lt": "<", "gt": ">", "nbsp": " "]
        var out = "", rest = Substring(s)
        while let a = rest.firstIndex(of: "&") {
            out += rest[..<a]
            let tail = rest[rest.index(after: a)...]
            if let b = tail.prefix(10).firstIndex(of: ";") {
                let name = tail[..<b]
                var char: String?
                if name.hasPrefix("#x") || name.hasPrefix("#X") {
                    char = UInt32(name.dropFirst(2), radix: 16).flatMap(Unicode.Scalar.init).map { String(Character($0)) }
                } else if name.hasPrefix("#") {
                    char = UInt32(name.dropFirst()).flatMap(Unicode.Scalar.init).map { String(Character($0)) }
                } else {
                    char = named[name.lowercased()]
                }
                if let char {
                    out += char
                    rest = tail[tail.index(after: b)...]
                    continue
                }
            }
            out += "&"
            rest = tail
        }
        return out + rest
    }

}
