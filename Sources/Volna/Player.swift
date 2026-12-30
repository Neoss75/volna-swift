import AVFoundation
import MediaPlayer
import UIKit
import WidgetKit

/// Playback position, published separately so that the whole screen does not redraw four times a second.
@MainActor
final class PlaybackClock: ObservableObject {
    @Published var time: Double = 0
}

enum RepeatMode: String { case off, all, one }

/// Queue, transport, crossfade, sleep timer and the lock screen. The sound itself is in AudioGraph.
@MainActor
final class Player: ObservableObject {
    @Published private(set) var queue: [UUID] = []
    @Published private(set) var qi = -1
    @Published private(set) var isPlaying = false {
        didSet { if isPlaying { letSleep() } }
    }
    @Published private(set) var duration: Double = 0
    @Published private(set) var shuffle = false
    @Published private(set) var repeatMode = RepeatMode.off
    @Published private(set) var sleepAt: Date?
    @Published private(set) var sleepAfterTrack = false
    /// Set while the radio is on (or paused); the queue of songs waits meanwhile.
    @Published private(set) var radio: Station?
    let live: Radio
    /// Listens sent to ListenBrainz, when connected.
    let scrobbler = ListenBrainz()
    let extras: RadioExtras
    private var radioList: [UUID] = []
    private let stations: Stations
    private let headphones: Headphones

    let clock = PlaybackClock()
    let graph = AudioGraph()
    let analyzer: Analyzer

    private let library: Library
    private let settings: Settings
    private let stats: Stats
    #if DEBUG
    var demoStats: Stats { stats }
    #endif
    private let covers: CoverFinder
    private let nowPlaying = NowPlaying()

    private var orig: [UUID] = []
    private var active = 0
    private var savedTime: Double = 0
    private var timer: Timer?
    private var resumeAfterInterruption = false
    private var failures = 0
    private var failureSkip: Task<Void, Never>?
    private var fadeTask: Task<Void, Never>?
    private var sleepFade: Task<Void, Never>?
    private var riseTask: Task<Void, Never>?
    private var connectTask: Task<Void, Never>?
    private var backTask: Task<Void, Never>?
    /// Since when Volna is in the background without playing: iOS puts it to sleep a few seconds later.
    var leftAt: Date?
    /// Asks iOS not to put the paused player to sleep at once.
    private(set) var awake = UIBackgroundTaskIdentifier.invalid
    private var observers: [NSObjectProtocol] = []
    private var lastSave = Date.distantPast
    private var chainIndex: Int?
    private var chainTried: UUID?
    private var chainGain: Task<Void, Never>?
    /// An Ogg song being decoded before it can play.
    private var decoding: Task<Void, Never>?

    /// The sleep timer and the recording on the lock screen and in the Dynamic Island.
    private let activity = TimerActivityController()

    private var deck: Deck { graph.decks[active] }
    private var spare: Deck { graph.decks[1 - active] }

    init(library: Library, settings: Settings, stats: Stats, covers: CoverFinder, stations: Stations, headphones: Headphones) {
        self.stations = stations
        self.headphones = headphones
        live = Radio(graph: graph)
        extras = RadioExtras(covers: covers, settings: settings)
        self.library = library
        self.settings = settings
        self.stats = stats
        self.covers = covers
        analyzer = Analyzer(library: library)
        graph.apply(settings.v)
        settings.onChange = { [weak self] in self?.settingsChanged() }
        graph.correct(headphones.active, direct: settings.v.direct)
        headphones.onChange = { [weak self] in
            guard let self else { return }
            self.graph.correct(self.headphones.active, direct: self.settings.v.direct)
        }
        library.onRemove = { [weak self] in self?.removed($0) }
        library.onAdd = { [weak self] in self?.added($0) }
        scrobbler.flush()
        live.recorder.onSaved = { [weak library] in Task { await library?.addRecorded() } }
        activity.watch(self, title: { [weak self] in self?.widgetState.title ?? "" }, accent: { [weak settings] in settings?.v.accent ?? "" })
        analyzer.onDone = { [weak self] in self?.analyzed($0) }
        covers.onChange = { [weak self] in self?.publish() }
        for d in graph.decks {
            d.onEnd = { [weak self, weak d] in
                guard let self, let d, d === self.deck else { return }
                self.ended()
            }
            d.onChained = { [weak self, weak d] in
                guard let self, let d, d === self.deck else { return }
                self.chained()
            }
        }
        live.onInfo = { [weak self] in self?.matchRadio($0) }
        live.onFacts = { [weak self] f in
            guard let self, let s = self.radio else { return }
            self.stations.learn(s.id, f)
            self.stations.findLogo(s.id, site: self.live.info.site)
        }
        live.onTitle = { [weak self] in self?.radioTitleChanged() }
        extras.onChange = { [weak self] in if self?.radio != nil { self?.publish() } }
        live.onEnd = { [weak self] in self?.radioEnded($0) }
        stations.onChange = { [weak self] in self?.stationsChanged() }
        Logos.shared.onChange = { [weak self] in if self?.radio != nil { self?.publish() } }
        observe()
        restore()
        PlayerBridge.toggle = { [weak self] in self?.toggle() }
        PlayerBridge.next = { [weak self] in self?.next() }
        PlayerBridge.like = { [weak self] in
            guard let self, self.radio == nil, let t = self.current else { return }
            self.library.toggleFavourite(t.id)
        }
        PlayerBridge.previous = { [weak self] in self?.previous() }
        PlayerBridge.nextPreset = { [weak self] in self?.settings.nextPreset() }
        PlayerBridge.radio = { [weak self] in self?.radioButton() }
        PlayerBridge.shazam = { [weak self] in
            guard let self, let s = self.radio, self.isPlaying else { return }
            self.live.recognizer.recognize(self.live, station: s.name)
        }
        publishWidget()
    }

    /// The song; none while the radio is on.
    var current: Track? { radio == nil ? queued : nil }
    private var queued: Track? { qi >= 0 && qi < queue.count ? library.track(queue[qi]) : nil }

    /// Exact position, for the waveform that moves every frame.
    var position: Double { deck.file == nil ? savedTime : deck.position }

    // MARK: - A-B repeat

    /// A part of the song played round and round: A is marked first, then B.
    @Published private(set) var loopA: Double?
    @Published private(set) var loopB: Double?
    private var loopJump: DispatchWorkItem?

    /// One button: the start, then the end, then off.
    func markLoop() {
        guard radio == nil, current != nil, duration > 0 else { return }
        let now = position
        if loopB != nil {
            clearLoop()
            toast(tr("Повтор отрезка выключен"))
            return
        }
        guard let a = loopA else {
            loopA = now
            toast(tr("Начало отрезка: {}. Нажмите ещё раз в конце", formatTime(now)))
            return
        }
        // went back before A: the two marks change places
        let start = min(a, now), end = min(max(a, now), duration - 0.05)
        guard end - start >= 1 else {
            toast(tr("Отрезок слишком короткий, нужна хотя бы секунда"))
            return
        }
        loopA = start
        loopB = end
        toast(tr("Повтор отрезка {}–{}", formatTime(start), formatTime(end)))
        Haptic.tap()
        seek(to: start)
    }

    func clearLoop() {
        loopJump?.cancel()
        loopJump = nil
        loopA = nil
        loopB = nil
    }

    /// The timer comes five times a second: the exact jump is set up when B is near.
    private func checkLoop() {
        guard let a = loopA, let b = loopB, isPlaying, radio == nil else { return }
        let left = (b - position) / settings.v.effectiveRate
        if left <= 0.02 { return jumpLoop(a) }
        guard left < 0.3, loopJump == nil else { return }
        let w = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.loopJump = nil
                if self.loopB == b, self.loopA == a, self.isPlaying { self.jumpLoop(a) }
            }
        }
        loopJump = w
        DispatchQueue.main.asyncAfter(deadline: .now() + left, execute: w)
    }

    private func jumpLoop(_ a: Double) {
        loopJump?.cancel()
        loopJump = nil
        seek(to: a)
    }

    // MARK: - Queue

    func play(_ id: UUID, from list: [UUID]) {
        orig = list
        if shuffle {
            queue = [id] + list.filter { $0 != id }.shuffled()
            qi = 0
        } else {
            queue = list
            qi = list.firstIndex(of: id) ?? 0
        }
        failures = 0
        load(play: true)
    }

    func jump(to index: Int) {
        guard queue.indices.contains(index) else { return }
        qi = index
        failures = 0
        load(play: true)
    }

    func playShuffled(_ list: [UUID]) {
        guard let first = list.randomElement() else { return }
        shuffle = true
        play(first, from: list)
    }

    func playNext(_ id: UUID) { playNext([id]) }

    func enqueue(_ id: UUID) { enqueue([id]) }

    /// Songs right after the one playing, in their order: a whole album or playlist too.
    func playNext(_ ids: [UUID]) {
        guard let first = ids.first else { return }
        dropChain()
        guard radio == nil, qi >= 0, qi < queue.count else { play(first, from: ids); return }
        let after = queue[qi]
        queue.insert(contentsOf: ids, at: qi + 1)
        orig.insert(contentsOf: ids, at: (orig.firstIndex(of: after) ?? orig.count - 1) + 1)
        toast(ids.count == 1 ? tr("Сыграет следующей") : tr("Сыграют следующими: ") + plural(ids.count, tr("песня"), tr("песни"), tr("песен")))
        save()
    }

    func enqueue(_ ids: [UUID]) {
        guard !ids.isEmpty else { return }
        dropChain()
        queue.append(contentsOf: ids)
        orig.append(contentsOf: ids)
        toast(ids.count == 1 ? tr("Добавлено в очередь") : tr("В конец очереди: ") + plural(ids.count, tr("песня"), tr("песни"), tr("песен")))
        save()
    }

    /// Everything but the song playing goes away.
    func clearQueue() {
        dropChain()
        if qi >= 0, qi < queue.count {
            queue = [queue[qi]]
            qi = 0
        } else {
            queue = []
            qi = -1
        }
        orig = queue
        toast(tr("Очередь очищена"))
        save()
        publish()
    }

    func move(from: IndexSet, to: Int) {
        dropChain()
        let playing = qi >= 0 ? qi : nil
        var marked = queue.enumerated().map { ($0.offset, $0.element) }
        marked.move(fromOffsets: from, toOffset: to)
        queue = marked.map(\.1)
        if let playing { qi = marked.firstIndex { $0.0 == playing } ?? -1 }
        if !shuffle { orig = queue }
        save()
    }

    func removeFromQueue(at index: Int) {
        guard queue.indices.contains(index), index != qi else { return }
        dropChain()
        let id = queue.remove(at: index)
        if let i = orig.firstIndex(of: id) { orig.remove(at: i) }
        if index < qi { qi -= 1 }
        save()
    }

    func toggleShuffle() {
        dropChain()
        shuffle.toggle()
        let now = qi >= 0 && qi < queue.count ? queue[qi] : nil
        if shuffle {
            orig = queue
            if let now {
                queue = [now] + queue.filter { $0 != now }.shuffled()
                qi = 0
            } else {
                queue.shuffle()
            }
        } else if !orig.isEmpty {
            queue = orig
            qi = now.flatMap { orig.firstIndex(of: $0) } ?? -1
        }
        toast(shuffle ? tr("Перемешивание включено") : tr("Перемешивание выключено"))
        save()
    }

    func cycleRepeat() {
        dropChain()
        repeatMode = repeatMode == .off ? .all : repeatMode == .all ? .one : .off
        toast(tr("Повтор: ") + (repeatMode == .off ? tr("выключен") : repeatMode == .all ? tr("вся очередь") : tr("один трек")))
        save()
    }

    private var newSongs: [UUID] = []
    private var newSongsTask: Task<Void, Never>?

    /// While all the songs are played, new ones join them; an album or a playlist stays as it is.
    /// A folder brings its songs one by one: they are taken together.
    private func added(_ ids: [UUID]) {
        newSongs += ids
        newSongsTask?.cancel()
        newSongsTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled, let self else { return }
            let known = Set(self.queue), new = self.newSongs.filter { !known.contains($0) && self.library.track($0) != nil }
            self.newSongs = []
            guard !new.isEmpty, self.qi >= 0, known.count + new.count == self.library.tracks.count else { return }
            let next = self.qi + 1
            // shuffled: somewhere among the songs still to come
            let place = { self.shuffle ? Int.random(in: next...max(next, self.queue.count)) : self.queue.count }
            let places = new.map { _ in place() }.sorted(by: >)
            // the song after this one may be prepared already
            if places.contains(next) || next >= self.queue.count { self.dropChain() }
            for (id, at) in zip(new.reversed(), places) { self.queue.insert(id, at: min(at, self.queue.count)) }
            self.orig.append(contentsOf: new)
            self.save()
        }
    }

    private func removed(_ ids: Set<UUID>) {
        dropChain()
        let now = qi >= 0 && qi < queue.count ? queue[qi] : nil
        queue.removeAll { ids.contains($0) }
        orig.removeAll { ids.contains($0) }
        if let now, ids.contains(now) {
            if radio == nil {
                pause()
                endFade()
                deck.unload()
            }
            qi = -1
            savedTime = 0
            duration = 0
            clock.time = 0
            publish()
        } else {
            qi = now.flatMap { queue.firstIndex(of: $0) } ?? -1
        }
        save()
    }

    // MARK: - Transport

    func toggle() { isPlaying ? pause() : resume() }

    func resume() {
        guard !isPlaying else { return }
        if radio != nil { return startRadio() }
        guard current != nil else {
            if let first = library.tracks.first {
                play(first.id, from: library.tracks.map(\.id))
            } else {
                toast(tr("Сначала добавьте музыку: «Песни» → «+»"))
            }
            return
        }
        sleepFade?.cancel()
        sleepFade = nil
        if riseTask == nil { graph.master = 1 } // else the alarm is still growing: no jump to full volume
        if deck.file == nil {
            load(play: true, at: savedTime)
            return
        }
        startDeck(at: deck.position)
    }

    private func startDeck(at time: Double) {
        forgetChain()
        if settings.v.matchRate, fadeTask == nil { graph.matchOutput(to: deck) }
        do { try graph.start() } catch {
            toast(tr("Не удалось включить звук: {}", "\(error.localizedDescription)"))
            isPlaying = false
            publish()
            return
        }
        deck.play(from: time)
        isPlaying = true
        // iOS ignores lock screen buttons registered before any sound plays, so this happens here
        nowPlaying.registerCommands(for: self)
        startTimer()
        publish()
    }

    func pause() {
        cancelFailureSkip()
        endFade()
        forgetChain()
        guard isPlaying else { return }
        if leftAt != nil { leftAt = Date() } // awake until now
        live.stop()
        deck.halt()
        graph.engine.pause()
        isPlaying = false
        stopTimer()
        if radio == nil { clock.time = position }
        publish()
        save()
        if leftAt != nil { stayAwake() }
    }

    func next() {
        if radio != nil { step(1) } else { advance(auto: false) }
    }

    private func advance(auto: Bool) {
        guard !queue.isEmpty else { return }
        if auto, repeatMode == .one {
            // heard once more: counts again
            stats.trackStarted()
            if let t = current { scrobbler.started(t.id) }
            startDeck(at: 0)
            return
        }
        if qi + 1 < queue.count {
            qi += 1
        } else if repeatMode == .all || !auto {
            qi = 0
        } else {
            pause()
            deck.rewind(to: 0)
            clock.time = 0
            publish()
            return
        }
        load(play: true)
    }

    /// Nothing before this song: the first one in the queue, unless the whole queue repeats.
    private var atStart: Bool { qi <= 0 && (repeatMode != .all || queue.count < 2) }

    /// The swipe. At the start of the queue the song goes on playing; returns false then.
    @discardableResult
    func previousTrack() -> Bool {
        if radio != nil {
            step(-1)
            return true
        }
        guard !queue.isEmpty else { return false }
        if atStart {
            toast(tr("Это начало списка"))
            return false
        }
        qi = qi > 0 ? qi - 1 : queue.count - 1
        load(play: true)
        return true
    }

    /// The button: back to the start of the song first, then to the previous one.
    func previous() {
        if radio != nil { return step(-1) }
        if position > 3 || atStart { seek(to: 0) } else { previousTrack() }
    }

    func seek(to time: Double) {
        guard radio == nil else { return }
        let t = max(0, min(time, max(0, duration)))
        endFade()
        forgetChain()
        if deck.file == nil {
            savedTime = t
        } else if isPlaying {
            deck.play(from: t)
        } else {
            deck.rewind(to: t)
        }
        clock.time = t
        publish()
        save()
    }

    private func load(play: Bool, at time: Double = 0) {
        cancelFailureSkip()
        closeRadio()
        clearLoop()
        guard let t = current else { return }
        endFade()
        forgetChain()
        deck.unload()
        duration = t.duration
        savedTime = time
        clock.time = time
        decoding?.cancel()
        if OggFile.handles(t.path), OggFile.cached(t.id) == nil, let access = library.open(t) {
            // the first time an Ogg song is decoded aside, so the screen does not stop meanwhile
            let id = t.id
            decoding = Task { [weak self] in
                let ok = await Task.detached(priority: .userInitiated) { (try? OggFile.playable(access.url, id: id)) != nil }.value
                guard let self, !Task.isCancelled, self.current?.id == id else { return }
                if ok { self.load(play: play, at: time) } else { self.markBad(t, OggFile.Failure.unreadable) }
            }
            return
        }
        do {
            try graph.load(library.open(t), t, into: deck)
        } catch {
            markBad(t, error)
            return
        }
        prepare(deck, t)
        duration = deck.duration
        if abs(t.duration - deck.duration) > 0.5 { library.update(t.id) { $0.duration = self.deck.duration } }
        failures = 0
        let start = time >= duration - 0.5 ? 0 : time
        deck.rewind(to: start)
        clock.time = start
        if play {
            startDeck(at: start)
        } else {
            publish()
        }
        save()
    }

    /// With "by genre" on, every song gets the setting of its genre; songs without one and the radio get your own setting back.
    func genreEQ(_ t: Track?) {
        guard settings.v.eqGenre else { return }
        let target = GenreEQ.preset(for: t?.genre)?.bands ?? settings.v.ownBands ?? settings.v.bands
        if settings.v.bands != target { settings.v.bands = target }
    }

    private func prepare(_ d: Deck, _ t: Track) {
        d.fade = 1
        genreEQ(t)
        d.gainDb = settings.v.effectiveNormalize ? (settings.v.gain(t) ?? 0) : 0
        stats.trackStarted()
        scrobbler.started(t.id)
        if t.bad == true { library.update(t.id) { $0.bad = false } }
        analyzer.request(t, first: true)
        covers.auto(t)
        if settings.v.lyricsAuto { LyricsAuto.look(t, library: library) }
        if qi + 1 < queue.count, let n = library.track(queue[qi + 1]) {
            covers.auto(n)
            // its silence is found before it comes
            analyzer.request(n, first: false)
            // the next Ogg song is decoded in advance, then it follows without a gap
            if OggFile.handles(n.path), OggFile.cached(n.id) == nil, let a = library.open(n) {
                let id = n.id
                Task.detached(priority: .utility) { _ = try? OggFile.playable(a.url, id: id) }
            }
        }
    }

    private func cancelFailureSkip() {
        failureSkip?.cancel()
        failureSkip = nil
    }

    private func markBad(_ t: Track, _ error: Error) {
        cancelFailureSkip()
        deck.halt()
        library.update(t.id) { $0.bad = true }
        toast("\(t.title.quoted): \(error is OpenError ? error.localizedDescription : tr("не удалось открыть файл"))")
        failures += 1
        let wasPlaying = isPlaying
        if wasPlaying, queue.count > 1, failures < queue.count, qi + 1 < queue.count {
            let id = t.id
            failureSkip = Task { [weak self] in
                try? await Task.sleep(for: .seconds(1.2))
                guard let self, !Task.isCancelled else { return }
                self.failureSkip = nil
                guard self.isPlaying, self.radio == nil, self.current?.id == id else { return }
                guard self.queue.indices.contains(self.qi + 1) else { self.pause(); return }
                self.qi += 1
                self.load(play: true)
            }
        } else {
            isPlaying = false
            stopTimer()
        }
        publish()
    }

    private func ended() {
        // the end of the song is B: round again
        if let a = loopA, loopB != nil, current != nil {
            deck.play(from: a)
            clock.time = a
            return
        }
        stats.flush()
        if sleepAfterTrack {
            sleepAfterTrack = false
            pause()
            deck.rewind(to: 0)
            clock.time = 0
            toast(tr("Таймер сна: воспроизведение остановлено"))
            return
        }
        advance(auto: true)
    }

    // MARK: - Radio

    /// The radio button of the Control Centre: the radio on or paused, else the last station,
    /// else the first one in the list (favourites come first).
    func radioButton() {
        if radio != nil { toggle(); return }
        let last = stations.station(UserDefaults.standard.string(forKey: "radio.last").flatMap(UUID.init(uuidString:)))
        guard let s = last ?? stations.ordered.first else { return }
        play(s, from: stations.ordered.map(\.id))
    }

    /// The «Radio» button of the bottom menu while the songs are on: the last station plays, from its list.
    /// False when there is no last station: the list of stations opens instead.
    @discardableResult
    func switchToRadio() -> Bool {
        guard radio == nil, let s = stations.station(UserDefaults.standard.string(forKey: "radio.last").flatMap(UUID.init(uuidString:))) else { return false }
        play(s, from: radioList.contains(s.id) ? radioList : stations.ordered.map(\.id))
        return true
    }

    /// The «Songs» button while the radio is on: back to the song where it was, and it plays on.
    @discardableResult
    func switchToSongs() -> Bool {
        // `current` is nil while the radio plays: the song waiting in the queue counts
        guard radio != nil, queued != nil else { return false }
        leaveRadio()
        resume()
        return true
    }

    /// «Play at launch»: what was on when the player was closed, the station or the song from its place.
    func playAtLaunch() {
        guard radio != nil || queued != nil else { return }
        resumeSoftly()
    }

    static let softSeconds = 10.0

    /// Music that starts without a touch on the player: quietly at first, if that is chosen.
    func resumeSoftly() {
        guard !isPlaying else { return }
        if settings.v.softStart { rise(over: Self.softSeconds, from: 0.08) }
        resume()
    }

    /// Paused in the background: about 30 more seconds, all that iOS gives, to notice headphones.
    private func stayAwake() {
        guard settings.v.playOnConnect, !isPlaying, awake == .invalid else { return }
        awake = UIApplication.shared.beginBackgroundTask(withName: "headphones") { [weak self] in
            MainActor.assumeIsolated { self?.letSleep() }
        }
    }

    private func letSleep() {
        guard awake != .invalid else { return }
        UIApplication.shared.endBackgroundTask(awake)
        awake = .invalid
    }

    /// Headphones appeared: go on with what was on, if that is chosen.
    private func headphonesConnected() {
        guard settings.v.playOnConnect, !isPlaying, radio != nil || queued != nil else { return }
        // a sleeping app hears about it only when it is opened again, maybe hours later
        if let leftAt, Date().timeIntervalSince(leftAt) > 60 { return }
        let since = Date()
        connectTask?.cancel()
        connectTask = Task { [weak self] in
            // Bluetooth needs a moment: at first the sound may still go to the speaker
            try? await Task.sleep(for: .seconds(1))
            guard let self, !Task.isCancelled, Date().timeIntervalSince(since) < 10, !self.isPlaying, Headphones.plugged,
                  !AVAudioSession.sharedInstance().isOtherAudioPlaying, self.graph.claim() else { return }
            self.resumeSoftly()
        }
    }

    func play(_ s: Station, from list: [UUID]) {
        UserDefaults.standard.set(s.id.uuidString, forKey: "radio.last")
        clearLoop()
        if radio == nil {
            // the song goes on from here later
            savedTime = position
            endFade()
            forgetChain()
            deck.unload()
            stats.flush()
        }
        radio = s
        radioList = list
        genreEQ(nil)
        startRadio()
    }

    private func startRadio() {
        cancelFailureSkip()
        guard let s = radio else { return }
        guard let url = URL(string: s.url) else { return radioEnded(tr("Это не похоже на ссылку")) }
        sleepFade?.cancel()
        sleepFade = nil
        if riseTask == nil { graph.master = 1 } // else the alarm is still growing: no jump to full volume
        live.stop()
        applyGraph()
        deck.fade = 1
        deck.gainDb = 0
        do { try graph.start() } catch {
            return radioEnded(error.localizedDescription)
        }
        isPlaying = true
        clock.time = 0
        stats.trackStarted()
        live.start(url, on: deck)
        nowPlaying.registerCommands(for: self)
        startTimer()
        publish()
        save()
    }

    /// Back to the songs: the last one stays paused where it was.
    func leaveRadio() {
        guard radio != nil else { return }
        pause()
        closeRadio()
        duration = current?.duration ?? 0
        clock.time = savedTime
        publish()
        save()
    }

    private func closeRadio() {
        guard radio != nil else { return }
        live.stop()
        radio = nil
        applyGraph()
    }

    private func step(_ by: Int) {
        let list = radioList.filter { stations.station($0) != nil }
        guard let now = radio, !list.isEmpty else { return }
        let i = list.firstIndex(of: now.id) ?? 0
        if let s = stations.station(list[(i + by + list.count) % list.count]) { play(s, from: radioList) }
    }

    /// The place of the station in its list, from 1.
    var radioPlace: (Int, Int)? {
        guard let now = radio else { return nil }
        let list = radioList.filter { stations.station($0) != nil }
        return list.firstIndex(of: now.id).map { ($0 + 1, list.count) }
    }

    private func matchRadio(_ rate: Double) {
        guard settings.v.matchRate else { return }
        graph.matchOutput(rate: rate)
        try? graph.start()
    }

    private func radioTitleChanged() {
        if sleepAfterTrack, live.state == .playing {
            sleepAfterTrack = false
            pause()
            toast(tr("Таймер сна: воспроизведение остановлено"))
        }
        publish()
    }

    /// The station went silent for good; `why` is nil at the end of a file on a server.
    private func radioEnded(_ why: String?) {
        guard let s = radio else { return }
        stations.problems[s.id] = why
        if let why { toast("\(s.name.quoted): \(why)") }
        if isPlaying {
            pause()
        } else {
            publish()
            save()
        }
    }

    private func stationsChanged() {
        guard let now = radio else { return }
        if let s = stations.station(now.id) {
            if s != now { radio = s }
            publish()
        } else {
            leaveRadio()
        }
    }

    /// Radio cannot play faster than it comes.
    private func applyGraph() {
        var v = settings.v
        if radio != nil { v.rate = 1 }
        graph.apply(v)
        live.reserve = v.radioBuffer
    }

    // MARK: - No gaps

    /// Shortly before the end puts the next song right behind the current one. Skipped when the formats differ
    /// (then the song is loaded the usual way) and when crossfade is on.
    private func maybeChain() {
        guard settings.v.gapless, settings.v.crossfade == 0, isPlaying, chainIndex == nil, !sleepAfterTrack, loopB == nil,
              queue.indices.contains(qi), duration - deck.position < 10, chainTried != queue[qi] else { return }
        chainTried = queue[qi]
        let ni = repeatMode == .one ? qi : qi + 1 < queue.count ? qi + 1 : repeatMode == .all ? 0 : -1
        guard ni >= 0, let t = library.track(queue[ni]), t.bad != true, let access = library.open(t), let url = OggFile.ready(access.url, id: t.id),
              let file = try? AVAudioFile(forReading: url), deck.chain(access, file, t) else { return }
        chainIndex = ni
        guard settings.v.effectiveNormalize, let gain = settings.v.gain(t) else { return }
        // the callback comes when the old song is heard to its end; the loudness has to change when the new one is mixed
        let wait = (duration - deck.position) / settings.v.effectiveRate
        chainGain = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, wait)))
            if !Task.isCancelled { self?.deck.gainDb = gain }
        }
    }

    private func chained() {
        guard let ni = chainIndex, queue.indices.contains(ni), let t = library.track(queue[ni]) else {
            forgetChain()
            load(play: true)
            return
        }
        forgetChain()
        stats.flush()
        qi = ni
        prepare(deck, t)
        duration = deck.duration
        clock.time = deck.position
        publish()
        save()
    }

    private func forgetChain() {
        chainGain?.cancel()
        chainGain = nil
        chainIndex = nil
        chainTried = nil
    }

    /// The order has changed while the next song was already scheduled: play the rest of this one anew.
    private func dropChain() {
        guard chainIndex != nil else {
            chainTried = nil
            return
        }
        forgetChain()
        deck.play(from: deck.position)
        applyLoudness()
    }

    // MARK: - Crossfade

    private func maybeCrossfade() {
        let xf = settings.v.crossfade
        guard xf > 0, isPlaying, fadeTask == nil, !sleepAfterTrack, repeatMode != .one, !queue.isEmpty, loopB == nil else { return }
        guard duration >= xf * 2 + 4 else { return }
        let left = (duration - deck.position) / settings.v.effectiveRate
        guard left <= xf, left > 0.4 else { return }
        let ni = qi + 1 < queue.count ? qi + 1 : (repeatMode == .all ? 0 : -1)
        guard ni >= 0, let t = library.track(queue[ni]), t.bad != true else { return }
        // not decoded yet (the queue has just changed): decoding here would freeze the screen, so it starts the usual way
        if OggFile.handles(t.path), OggFile.cached(t.id) == nil { return }

        let old = deck, new = spare
        do { try graph.load(library.open(t), t, into: new) } catch { return } // the song just ends normally
        stats.flush()
        prepareNext(new, t, index: ni)
        new.fade = 0
        new.play(from: 0)
        publish()
        let length = max(0.5, left)
        fadeTask = Task { [weak self] in
            let t0 = Date()
            while !Task.isCancelled {
                let k = min(1, Date().timeIntervalSince(t0) / length)
                old.fade = Float(1 - k)
                new.fade = Float(k)
                if k >= 1 { break }
                try? await Task.sleep(for: .milliseconds(25))
            }
            guard !Task.isCancelled else { return }
            old.unload()
            old.fade = 1
            self?.fadeTask = nil
        }
    }

    private func prepareNext(_ d: Deck, _ t: Track, index: Int) {
        active = 1 - active
        qi = index
        prepare(d, t)
        duration = d.duration
        clock.time = 0
        save()
    }

    private func endFade() {
        guard let task = fadeTask else { return }
        task.cancel()
        fadeTask = nil
        spare.unload()
        spare.fade = 1
        deck.fade = 1
    }

    // MARK: - Sleep timer

    /// The timer was changed while the sound was already fading: it comes back, the music goes on.
    private func cancelSleepFade() {
        guard let task = sleepFade else { return }
        task.cancel()
        sleepFade = nil
        graph.master = 1
    }

    func sleep(minutes: Int?) {
        cancelSleepFade()
        sleepAfterTrack = false
        sleepAt = minutes.map { Date().addingTimeInterval(Double($0) * 60) }
    }

    /// Stops at a clock time.
    func sleep(at date: Date) {
        cancelSleepFade()
        sleepAfterTrack = false
        sleepAt = date
    }

    /// Wakes softly: the sound grows from almost silence to the full volume.
    func rise(over seconds: Double, from start: Double = 0.02) {
        riseTask?.cancel()
        riseTask = nil
        guard seconds > 0 else {
            graph.master = 1
            return
        }
        graph.master = Float(start)
        riseTask = Task { [weak self] in
            let steps = max(1, Int(seconds * 10))
            var i = 0, silent = 0
            // a station first fills its buffer: only what is heard counts, but not longer than a minute of silence
            while i < steps, silent < 600 {
                try? await Task.sleep(for: .milliseconds(100))
                guard !Task.isCancelled, let self else { return }
                guard self.isPlaying, self.radio == nil || self.live.state == .playing else {
                    silent += 1
                    continue
                }
                silent = 0
                i += 1
                let k = Double(i) / Double(steps)
                self.graph.master = Float(start + (1 - start) * k * k)
            }
            guard let self, !Task.isCancelled else { return }
            self.graph.master = 1
            self.riseTask = nil
        }
    }

    func sleepAfterThisTrack() {
        cancelSleepFade()
        dropChain()
        sleepAt = nil
        sleepAfterTrack = true
    }

    private func checkSleep() {
        guard let at = sleepAt, at <= Date(), sleepFade == nil else { return }
        sleepAt = nil
        sleepFade = Task { [weak self] in
            for i in 0..<80 {
                try? await Task.sleep(for: .milliseconds(50))
                if Task.isCancelled { return }
                self?.graph.master = Float(1 - Double(i + 1) / 80)
            }
            guard let self else { return }
            self.sleepFade = nil
            self.pause()
            self.graph.master = 1
            toast(tr("Таймер сна: воспроизведение остановлено"))
        }
    }

    // MARK: - Settings, analysis, lock screen

    private func settingsChanged() {
        applyGraph()
        if settings.v.crossfade > 0 || !settings.v.gapless { dropChain() }
        applyLoudness()
        publish()
    }

    private func applyLoudness() {
        deck.gainDb = settings.v.effectiveNormalize ? (current.flatMap { settings.v.gain($0) } ?? 0) : 0
    }

    private func analyzed(_ id: UUID) {
        if current?.id == id { applyLoudness() }
    }

    /// The profile of the headphones that is heard now.
    var headphoneProfile: String? { settings.v.direct ? nil : headphones.active?.name }

    /// The decoded song, before anything else happens to it.
    var sourceFormat: AVAudioFormat? {
        radio == nil ? deck.file?.processingFormat : AVAudioFormat(standardFormatWithSampleRate: live.info.rate, channels: AVAudioChannelCount(max(1, live.info.channels)))
    }

    func publish() {
        extras.update(radio == nil ? nil : live.artistAndSong)
        if let s = radio {
            let song = live.artistAndSong, image = extras.cover ?? Logos.shared.image(s)
            let title = song?.title ?? s.name, artist = song.map { $0.artist.isEmpty ? s.name : $0.artist } ?? tr("Радио")
            nowPlaying.update(station: s.name, title: title, artist: artist, artwork: image, playing: isPlaying)
            updateWidget(title, artist, image, "\(s.id)")
            return
        }
        let t = current
        let image = t.flatMap { $0.hasArtwork ? ArtworkStore.image(for: $0.id) : nil }
        nowPlaying.update(track: t, artwork: image, elapsed: position, duration: duration, rate: isPlaying ? settings.v.effectiveRate : 0)
        updateWidget(t?.title ?? "", t?.artist ?? "", image, t.map { "\($0.id)" } ?? "")
    }

    private var widgetState = WidgetState.load()

    private func updateWidget(_ title: String, _ artist: String, _ image: UIImage?, _ key: String) {
        var s = WidgetState()
        s.title = title
        s.artist = artist
        s.playing = isPlaying
        s.accent = settings.v.accent
        s.lang = Lang.current.rawValue
        s.preset = settings.presetName
        if !key.isEmpty, let image { s.coverVersion = "\(key) \(ObjectIdentifier(image).hashValue)" }
        guard s != widgetState else { return }
        if s.coverVersion != widgetState.coverVersion { WidgetState.saveCover(image) }
        widgetState = s
        activity.retitle(title)
        s.save()
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// At the start: the widget only, the lock screen still belongs to another app.
    private func publishWidget() {
        if let s = radio { return updateWidget(s.name, tr("Радио"), Logos.shared.image(s), "\(s.id)") }
        let t = current
        updateWidget(t?.title ?? "", t?.artist ?? "", t.flatMap { $0.hasArtwork ? ArtworkStore.image(for: $0.id) : nil }, t.map { "\($0.id)" } ?? "")
    }

    // MARK: - Session

    /// The lists as last written: the place in the song is saved every 5 seconds, a queue of thousands only when it changes.
    private var savedLists: (queue: [UUID], orig: [UUID], radio: [UUID])?

    func save() {
        let d = UserDefaults.standard
        d.set(radio?.id.uuidString, forKey: "session.radio")
        lastSave = Date()
        if savedLists?.queue != queue || savedLists?.orig != orig || savedLists?.radio != radioList {
            d.set(radioList.map(\.uuidString), forKey: "session.radioList")
            d.set(queue.map(\.uuidString), forKey: "session.queue")
            d.set(orig.map(\.uuidString), forKey: "session.orig")
            savedLists = (queue, orig, radioList)
        }
        d.set(qi, forKey: "session.qi")
        d.set(position, forKey: "session.time")
        d.set(shuffle, forKey: "session.shuffle")
        d.set(repeatMode.rawValue, forKey: "session.repeat")
    }

    private func restore() {
        let d = UserDefaults.standard
        func ids(_ key: String) -> [UUID] { (d.stringArray(forKey: key) ?? []).compactMap(UUID.init(uuidString:)).filter { library.track($0) != nil } }
        let saved = d.stringArray(forKey: "session.queue") ?? []
        let savedIndex = d.object(forKey: "session.qi") as? Int ?? -1
        queue = ids("session.queue")
        orig = ids("session.orig")
        shuffle = d.bool(forKey: "session.shuffle")
        repeatMode = RepeatMode(rawValue: d.string(forKey: "session.repeat") ?? "") ?? .off
        if saved.indices.contains(savedIndex), let id = UUID(uuidString: saved[savedIndex]), let i = queue.firstIndex(of: id) {
            qi = saved.count == queue.count ? savedIndex : i
            savedTime = d.double(forKey: "session.time")
            duration = current?.duration ?? 0
            clock.time = savedTime
            if let t = current { analyzer.request(t, first: true) }
        }
        radioList = (d.stringArray(forKey: "session.radioList") ?? []).compactMap(UUID.init(uuidString:))
        radio = stations.station(d.string(forKey: "session.radio").flatMap(UUID.init(uuidString:)))
    }

    // MARK: - Interruptions and the timer

    private func observe() {
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            let info = note.userInfo
            let type = (info?[AVAudioSessionInterruptionTypeKey] as? UInt).flatMap(AVAudioSession.InterruptionType.init(rawValue:))
            let options = AVAudioSession.InterruptionOptions(rawValue: info?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0)
            MainActor.assumeIsolated { self?.interruption(type, options) }
        })
        observers.append(center.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
            let raw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt ?? 0
            // headphones unplugged or Bluetooth gone: pause, like every player does
            switch AVAudioSession.RouteChangeReason(rawValue: raw) {
            case .oldDeviceUnavailable?: MainActor.assumeIsolated { self?.pause() }
            case .newDeviceAvailable?: MainActor.assumeIsolated { self?.headphonesConnected() }
            default: break
            }
        })
        observers.append(center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.backTask?.cancel()
                self?.leftAt = Date()
                self?.stayAwake()
            }
        })
        observers.append(center.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.backTask?.cancel()
                self?.letSleep()
                // the old news, kept while asleep, come in the first moments
                self?.backTask = Task { [weak self] in
                    try? await Task.sleep(for: .seconds(2))
                    if !Task.isCancelled { self?.leftAt = nil }
                }
            }
        })
        observers.append(center.addObserver(forName: .AVAudioEngineConfigurationChange, object: graph.engine, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.outputChanged() }
        })
    }

    private func interruption(_ type: AVAudioSession.InterruptionType?, _ options: AVAudioSession.InterruptionOptions) {
        switch type {
        case .began?:
            if isPlaying {
                resumeAfterInterruption = true
                pause()
            }
        case .ended?:
            if resumeAfterInterruption, options.contains(.shouldResume) { resume() }
            resumeAfterInterruption = false
        default:
            break
        }
    }

    /// The output changed (e.g. AirPods connected): the engine stopped, go on from the same place.
    private func outputChanged() {
        guard isPlaying, !graph.engine.isRunning else { return }
        if radio != nil { return startRadio() }
        let t = clock.time
        endFade()
        deck.halt()
        isPlaying = false
        deck.rewind(to: t)
        startDeck(at: t)
    }

    private func startTimer() {
        guard timer == nil else { return }
        // the time to sleep came while nothing played: it must not stop the music that starts now
        if let at = sleepAt, at <= Date() { sleepAt = nil }
        let t = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        stats.flush()
    }

    private func tick() {
        guard isPlaying else { return }
        if radio != nil {
            live.tick()
            if live.state == .playing {
                clock.time += 0.2
                if let s = radio { stats.tickRadio(s) }
            } else {
                stats.trackStarted() // the wait for the stream is not listening
            }
            checkSleep()
            return
        }
        clock.time = position
        if let t = current {
            stats.tick(t)
            scrobbler.tick(t)
        }
        checkLoop()
        maybeCrossfade()
        maybeChain()
        checkSleep()
        if Date().timeIntervalSince(lastSave) > 5 { save() }
    }
}
