import Foundation

/// Listening statistics; kept only on the phone.
@MainActor
final class Stats: ObservableObject {
    struct Entry: Codable {
        var plays = 0
        var seconds: Double = 0
        var title = ""
        var artist = ""
        var last: Date? // optional: entries saved by older builds do not have it
        /// Seconds by month, "2026-11".
        var months: [String: Double]?
        /// Seconds in the morning, the day, the evening and the night.
        var parts: [Double]?
    }

    /// The time of day: 5–11 morning, 11–17 day, 17–23 evening, 23–5 night.
    enum DayPart: Int, CaseIterable {
        case morning, day, evening, night

        static func of(_ date: Date = Date()) -> DayPart {
            switch Calendar.current.component(.hour, from: date) {
            case 5..<11: .morning
            case 11..<17: .day
            case 17..<23: .evening
            default: .night
            }
        }

        var name: String {
            switch self {
            case .morning: tr("Утро")
            case .day: tr("День")
            case .evening: tr("Вечер")
            case .night: tr("Ночь")
            }
        }
    }

    static func monthKey(_ date: Date = Date()) -> String {
        let c = Calendar.current.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", c.year ?? 0, c.month ?? 0)
    }

    /// The name of this month in the language of the app: «Ноябрь».
    static func monthName(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: Lang.current.rawValue)
        f.dateFormat = "LLLL"
        return f.string(from: date).capitalized(with: f.locale)
    }

    func seconds(_ id: UUID, month: String) -> Double { data.songs[id.uuidString]?.months?[month] ?? 0 }
    func seconds(_ id: UUID, part: DayPart) -> Double {
        guard let p = data.songs[id.uuidString]?.parts, p.count == DayPart.allCases.count else { return 0 }
        return p[part.rawValue]
    }

    struct Data: Codable {
        var songs: [String: Entry] = [:]
        var days: [String: Double] = [:]
        var total: Double = 0
        /// Radio stations by their mark: the time of listening, the name kept in case the station is removed.
        /// Optional: statistics saved by older builds and old backups do not have it.
        var radio: [String: Entry]?
    }

    @Published private(set) var data = Data()
    private var pending = Data()
    private var lastTick: Date?
    private var listened: Double = 0
    private var counted = false
    private var lastFlush = Date()
    /// Written one after another, away from the screen's thread: a year of listening is a lot to encode.
    private static let io = DispatchQueue(label: "volna.stats.save", qos: .utility)
    /// How often it is saved while the music plays; every stop and every new song saves it too.
    private static let every = 30.0

    init() {
        if let raw = UserDefaults.standard.data(forKey: "stats"), let d = try? JSONDecoder().decode(Data.self, from: raw) { data = d }
        pending = data
    }

    static func dayKey(_ date: Date = Date()) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    func trackStarted() {
        listened = 0
        counted = false
        lastTick = nil
    }

    func tick(_ t: Track) {
        let now = Date()
        defer { lastTick = now }
        guard let last = lastTick else { return }
        let dt = min(2, now.timeIntervalSince(last))
        var e = pending.songs[t.id.uuidString] ?? Entry()
        e.title = t.title
        e.artist = t.artist
        e.seconds += dt
        e.last = now
        var months = e.months ?? [:]
        months[Self.monthKey(now), default: 0] += dt
        // a year is enough
        if months.count > 13, let oldest = months.keys.min() { months[oldest] = nil }
        e.months = months
        var parts = e.parts ?? []
        if parts.count != DayPart.allCases.count { parts = Array(repeating: 0, count: DayPart.allCases.count) }
        parts[DayPart.of(now).rawValue] += dt
        e.parts = parts
        pending.total += dt
        pending.days[Self.dayKey(), default: 0] += dt
        listened += dt
        if !counted, listened >= min(30, (t.duration > 0 ? t.duration : 60) * 0.5) {
            counted = true
            e.plays += 1
        }
        pending.songs[t.id.uuidString] = e
        if now.timeIntervalSince(lastFlush) > Self.every { flush(keepTicking: true) }
    }

    /// A second or so of a station that plays. Counts into the total and the days too, but not into the songs.
    func tickRadio(_ s: Station) {
        let now = Date()
        defer { lastTick = now }
        guard let last = lastTick else { return }
        let dt = min(2, now.timeIntervalSince(last))
        var all = pending.radio ?? [:]
        var e = all[s.id.uuidString] ?? Entry()
        e.title = s.name
        e.seconds += dt
        e.last = now
        var months = e.months ?? [:]
        months[Self.monthKey(now), default: 0] += dt
        if months.count > 13, let oldest = months.keys.min() { months[oldest] = nil }
        e.months = months
        all[s.id.uuidString] = e
        pending.radio = all
        pending.total += dt
        pending.days[Self.dayKey(), default: 0] += dt
        if now.timeIntervalSince(lastFlush) > Self.every { flush(keepTicking: true) }
    }

    func flush(keepTicking: Bool = false) {
        lastFlush = Date()
        if !keepTicking { lastTick = nil }
        for key in pending.days.keys.sorted().dropLast(90) { pending.days[key] = nil }
        data = pending
        let d = data
        Self.io.async {
            if let raw = try? JSONEncoder().encode(d) { UserDefaults.standard.set(raw, forKey: "stats") }
        }
    }

    /// Waits until everything is written, when the app goes to the background.
    func saveNow() {
        flush(keepTicking: true)
        Self.io.sync {}
    }

    /// From a backup.
    func replace(_ d: Data) {
        pending = d
        flush()
    }

    /// Songs of a backup recognised under their new marks.
    func rename(_ map: [UUID: UUID]) {
        flush(keepTicking: true)
        for (old, new) in map {
            guard let e = pending.songs.removeValue(forKey: old.uuidString) else { continue }
            var n = pending.songs[new.uuidString] ?? Entry(title: e.title, artist: e.artist)
            n.plays += e.plays
            n.seconds += e.seconds
            n.last = [n.last, e.last].compactMap { $0 }.max()
            // the months and the times of day go along, or the lists and the year would lose them
            if let m = e.months { n.months = (n.months ?? [:]).merging(m, uniquingKeysWith: +) }
            if let p = e.parts, p.count == DayPart.allCases.count {
                let q = n.parts.flatMap { $0.count == p.count ? $0 : nil } ?? Array(repeating: 0, count: p.count)
                n.parts = zip(p, q).map { $0 + $1 }
            }
            pending.songs[new.uuidString] = n
        }
        flush(keepTicking: true)
    }

    func reset() {
        pending = Data()
        flush()
        toast(tr("Статистика сброшена"))
    }

    func entry(_ id: UUID) -> Entry? { data.songs[id.uuidString] }

    var plays: Int { data.songs.values.reduce(0) { $0 + $1.plays } }
    var today: Double { data.days[Self.dayKey()] ?? 0 }

    var summary: String {
        if data.total < 1 { return tr("Пока ничего не прослушано. Статистика копится сама, пока играет музыка.") }
        return tr("Всего {} · {} · сегодня {}", "\(formatSpan(data.total))", "\(plural(plays, tr("прослушивание"), tr("прослушивания"), tr("прослушиваний")))", "\(formatSpan(today))")
    }

    var topSongs: [Entry] {
        Array(data.songs.values.filter { $0.plays > 0 || $0.seconds >= 10 }
            .sorted { $0.plays != $1.plays ? $0.plays > $1.plays : $0.seconds > $1.seconds }.prefix(10))
    }

    /// The stations listened to the longest.
    var topStations: [(name: String, seconds: Double)] {
        Array((data.radio ?? [:]).values.filter { $0.seconds >= 10 }.sorted { $0.seconds > $1.seconds }.prefix(10)
            .map { (name: $0.title, seconds: $0.seconds) })
    }

    var radioSeconds: Double { (data.radio ?? [:]).values.reduce(0) { $0 + $1.seconds } }

    var topArtists: [(name: String, seconds: Double)] {
        var sums: [String: Double] = [:]
        for e in data.songs.values { sums[e.artist.isEmpty ? tr("Неизвестный исполнитель") : e.artist, default: 0] += e.seconds }
        return Array(sums.map { (name: $0.key, seconds: $0.value) }.sorted { $0.seconds > $1.seconds }.prefix(5))
    }

    /// Last 7 days, oldest first.
    var week: [(date: Date, minutes: Double)] {
        (0..<7).reversed().compactMap { back in
            guard let d = Calendar.current.date(byAdding: .day, value: -back, to: Date()) else { return nil }
            return (date: d, minutes: (data.days[Self.dayKey(d)] ?? 0) / 60)
        }
    }

    // MARK: - The year

    /// What a year of listening comes to, from the seconds by month.
    struct Year {
        struct Song {
            let id: UUID?
            let title: String
            let artist: String
            let seconds: Double
        }

        let year: Int
        /// Songs and radio together.
        var seconds: Double = 0
        var radioSeconds: Double = 0
        /// Songs heard for a minute or more.
        var songCount = 0
        var songs: [Song] = []
        var artists: [(name: String, seconds: Double)] = []
        var stations: [(name: String, seconds: Double)] = []
        /// "2026-11" and its seconds.
        var bestMonth: (key: String, seconds: Double)?
        /// Over all the time, as the times of day are not kept by month.
        var dayPart: DayPart?
        /// Minutes in each month, January first.
        var months: [Double] = Array(repeating: 0, count: 12)

        /// An hour is enough to sum up: the button and the choice of the year ask the same.
        var isEnough: Bool { seconds >= 3600 }
    }

    func year(_ y: Int) -> Year {
        var out = Year(year: y)
        let prefix = String(format: "%04d-", y)
        func inYear(_ e: Entry) -> Double {
            (e.months ?? [:]).reduce(0) { $1.key.hasPrefix(prefix) ? $0 + $1.value : $0 }
        }
        var monthSums: [String: Double] = [:]
        var artistSums: [String: Double] = [:]
        var parts = Array(repeating: 0.0, count: DayPart.allCases.count)
        var songs: [Year.Song] = []
        for (key, e) in data.songs {
            for (m, v) in e.months ?? [:] where m.hasPrefix(prefix) { monthSums[m, default: 0] += v }
            let s = inYear(e)
            guard s > 0 else { continue }
            out.seconds += s
            if s >= 60 { out.songCount += 1 }
            songs.append(Year.Song(id: UUID(uuidString: key), title: e.title, artist: e.artist, seconds: s))
            artistSums[e.artist.isEmpty ? tr("Неизвестный исполнитель") : e.artist, default: 0] += s
            if let p = e.parts, p.count == parts.count { parts = zip(parts, p).map { $0 + $1 } }
        }
        var stations: [(name: String, seconds: Double)] = []
        for e in (data.radio ?? [:]).values {
            // stations heard before the radio was counted by month: their whole time, if they were last heard this year
            let s: Double
            if let m = e.months {
                s = m.reduce(0) { $1.key.hasPrefix(prefix) ? $0 + $1.value : $0 }
                for (k, v) in m where k.hasPrefix(prefix) { monthSums[k, default: 0] += v }
            } else {
                s = e.last.map { Calendar.current.component(.year, from: $0) == y } == true ? e.seconds : 0
            }
            guard s > 0 else { continue }
            out.radioSeconds += s
            stations.append((name: e.title, seconds: s))
        }
        out.seconds += out.radioSeconds
        out.songs = Array(songs.sorted { $0.seconds > $1.seconds }.prefix(5))
        out.artists = Array(artistSums.map { (name: $0.key, seconds: $0.value) }.sorted { $0.seconds > $1.seconds }.prefix(3))
        out.stations = Array(stations.filter { $0.seconds >= 60 }.sorted { $0.seconds > $1.seconds }.prefix(3))
        out.bestMonth = monthSums.max { $0.value < $1.value }.map { (key: $0.key, seconds: $0.value) }
        for (k, v) in monthSums { if let m = Int(k.suffix(2)), (1...12).contains(m) { out.months[m - 1] += v / 60 } }
        if let top = parts.max(), top > 0, let i = parts.firstIndex(of: top) { out.dayPart = DayPart(rawValue: i) }
        return out
    }

    /// The year to sum up: the last one in January if it has enough, otherwise this one.
    func summedYear(_ date: Date = Date()) -> Int {
        let now = Calendar.current.dateComponents([.year, .month], from: date)
        let y = now.year ?? 2026
        return now.month == 1 && year(y - 1).isEnough ? y - 1 : y
    }

    /// «Ноябрь» for "2026-11".
    static func monthName(key: String) -> String {
        let p = key.split(separator: "-").compactMap { Int($0) }
        guard p.count == 2, let d = Calendar.current.date(from: DateComponents(year: p[0], month: p[1], day: 1)) else { return key }
        return monthName(d)
    }
}
