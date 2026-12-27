#if DEBUG
import AVFoundation
import Foundation

extension Demo {
    /// The lists by month and by time of day, and the silence at the ends of a song.
    static func smartTest(_ library: Library, _ player: Player, _ check: (String, Bool, String) -> Void, _ wait: (Double) async -> Void) async {
        // the time of day
        func at(_ h: Int) -> Date { Calendar.current.date(bySettingHour: h, minute: 30, second: 0, of: Date()) ?? Date() }
        check("time of day", [at(4), at(5), at(10), at(11), at(16), at(17), at(22), at(23)].map { Stats.DayPart.of($0) }
            == [.night, .morning, .morning, .day, .day, .evening, .evening, .night], "")
        check("month key", Stats.monthKey().count == 7 && !Stats.monthName().isEmpty, Stats.monthKey() + " " + Stats.monthName())

        // the lists come from the statistics
        let stats = Stats(), saved = stats.data, ids = library.tracks.map(\.id)
        guard ids.count >= 3 else { return check("smart lists: songs", false, "\(ids.count)") }
        var d = Stats.Data()
        let now = Stats.DayPart.of(), other = Stats.DayPart(rawValue: (now.rawValue + 1) % 4) ?? .day
        func parts(_ here: Double, _ there: Double) -> [Double] {
            var p = [Double](repeating: 0, count: 4)
            p[now.rawValue] = here
            p[other.rawValue] = there
            return p
        }
        d.songs[ids[0].uuidString] = Stats.Entry(plays: 3, seconds: 300, title: "a", artist: "", months: [Stats.monthKey(): 300], parts: parts(300, 0))
        d.songs[ids[1].uuidString] = Stats.Entry(plays: 5, seconds: 900, title: "b", artist: "", months: [Stats.monthKey(): 600, "2001-01": 300], parts: parts(100, 800))
        d.songs[ids[2].uuidString] = Stats.Entry(plays: 1, seconds: 30, title: "c", artist: "", months: [Stats.monthKey(): 30], parts: parts(30, 0))
        stats.replace(d)
        let month = library.songs(in: .month, stats: stats).map(\.id), part = library.songs(in: .dayPart, stats: stats).map(\.id)
        check("list of the month", month == [ids[1], ids[0]], "\(month.count)")
        // the second song is heard mostly at another time, the third too little
        check("list of the time of day", part == [ids[0]], "\(part.count)")
        // the year: only this year's months, the radio too, the top song first
        var radio = Stats.Entry(seconds: 7200, title: "Станция", months: [Stats.monthKey(): 3600, "2001-01": 3600])
        radio.last = Date()
        d.radio = [UUID().uuidString: radio]
        stats.replace(d)
        let thisYear = Calendar.current.component(.year, from: Date()), y = stats.year(thisYear)
        check("year in review", abs(y.seconds - (930 + 3600)) < 1 && y.radioSeconds == 3600 && y.songs.first?.id == ids[1]
              && y.songCount == 2 && y.stations.first?.name == "Станция" && y.bestMonth?.key == Stats.monthKey()
              && stats.year(2001).seconds == 300 + 3600 && abs(y.months.reduce(0, +) - (930 + 3600) / 60) < 0.1,
              "\(Int(y.seconds)) \(y.songCount) \(y.bestMonth?.key ?? "-")")
        // January sums up the last year only when it has an hour, or the button would vanish until February
        func summed(_ month: Int) -> Int {
            stats.summedYear(Calendar.current.date(from: DateComponents(year: 2002, month: month, day: 15)) ?? Date())
        }
        let full = [summed(1), summed(2)]
        d.radio = nil
        d.songs[ids[1].uuidString]?.months = ["2001-12": 1800, "2002-01": 3660]
        stats.replace(d)
        check("year in review: which year", full == [2001, 2002] && summed(1) == 2002 && stats.year(2002).isEnough, "\(full) \(summed(1))")
        let card = YearCard.image(y, cover: library.track(ids[1]), accent: .orange)
        check("year card", card?.size == YearCard.size, "\(card?.size ?? .zero)")
        stats.replace(saved)

        // silence: two seconds, a three second tone, two seconds
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("тишина.wav")
        let rate = 44100.0
        guard writeSilence(url, rate) else { return check("silence file", false, "") }
        let r = Analysis.run(url)
        check("silence found", abs((r?.soundStart ?? 0) - 2) < 0.05 && abs((r?.soundEnd ?? 0) - 5) < 0.05,
              String(format: "%.3f…%.3f", r?.soundStart ?? -1, r?.soundEnd ?? -1))
        guard let opened = try? AVAudioFile(forReading: url) else { return check("silence file", false, "") }
        var t = Track(id: UUID(), bookmark: Data(), path: url.path, title: "", artist: "", album: "", duration: 7, hasArtwork: false)
        t.soundStart = r?.soundStart
        t.soundEnd = r?.soundEnd
        let cut = Deck.part(of: opened, t)
        check("silence skipped", abs(Double(cut.first) / rate - 2) < 0.05 && abs(Double(cut.count) / rate - 3) < 0.05,
              String(format: "%.3f + %.3f", Double(cut.first) / rate, Double(cut.count) / rate))
        Deck.trimSilence = false
        let whole = Deck.part(of: opened, t)
        Deck.trimSilence = true
        check("silence kept when switched off", whole.first == 0 && whole.count == opened.length, "")
        // a quiet song is not cut to nothing, a short pause is left alone
        var quiet = t
        quiet.soundStart = 3
        quiet.soundEnd = 3.5
        var short = t
        short.soundStart = 0.1
        short.soundEnd = 6.9
        check("silence: only real pauses", Deck.part(of: opened, quiet).count == opened.length && Deck.part(of: opened, short).count == opened.length, "")
        try? FileManager.default.removeItem(at: url)
    }

    /// The file is closed when this returns, so it can be read.
    private static func writeSilence(_ url: URL, _ rate: Double) -> Bool {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 2),
              let file = try? AVAudioFile(forWriting: url, settings: [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: rate, AVNumberOfChannelsKey: 2,
                                                                      AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false],
                                          commonFormat: .pcmFormatFloat32, interleaved: false),
              let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(rate * 7)), let data = b.floatChannelData else {
            return false
        }
        b.frameLength = AVAudioFrameCount(rate * 7)
        for i in 0..<Int(rate * 7) {
            let t = Double(i) / rate, s: Float = t >= 2 && t < 5 ? Float(0.4 * sin(2 * .pi * 440 * t)) : Float.random(in: -0.0005...0.0005)
            data[0][i] = s
            data[1][i] = s
        }
        return (try? file.write(from: b)) != nil
    }
}
#endif
