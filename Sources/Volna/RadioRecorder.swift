import AVFoundation
import Foundation

/// Writes the station that plays into .m4a files in «Files» → «Volna» → «Radio», a new file for every song the station
/// names (or Shazam recognises). The sound is the decoded one, so every kind of stream is written the same way.
/// The files come into the library by themselves, like the songs sent over Wi-Fi.
@MainActor
final class RadioRecorder: ObservableObject {
    @Published private(set) var on = false
    @Published private(set) var since: Date?
    /// Songs saved since the recording started.
    @Published private(set) var saved = 0

    /// A file was saved: the library looks into the folder.
    var onSaved: (() -> Void)?

    /// Pieces shorter than this are jingles, news headlines or the end of a song caught at the start: not kept.
    nonisolated static let shortest = 20.0

    private let queue = DispatchQueue(label: "volna.radio.record", qos: .utility)
    private let writer = Writer()
    private var station = ""
    /// The name the next file gets; empty while nothing is known.
    private var name = ""
    /// A new file is opened with the next sound.
    private var needNew = true
    /// An in-progress recording is hidden from the library until it has been closed.
    private struct Draft: Sendable {
        let url: URL
        let filename: String
        let station: String
        let openedTitle: String
        var title: String
    }
    private var current: Draft?
    /// The format the file being written was opened with.
    private var format: AVAudioFormat?

    nonisolated static var folder: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Radio", isDirectory: true)
    }

    init() {
        // A recording cut off by the app being closed never got its final name: nothing to keep.
        // Done right here, not later on a queue: a later sweep could remove a file that has just been opened.
        Self.dropDrafts()
    }

    /// Removes the hidden files left by recordings that were never closed. Returns how many went.
    @discardableResult
    nonisolated static func dropDrafts() -> Int {
        let fm = FileManager.default
        let names = (try? fm.contentsOfDirectory(atPath: folder.path)) ?? []
        var n = 0
        for name in names where name.hasPrefix(".recording-") {
            if (try? fm.removeItem(at: folder.appendingPathComponent(name))) != nil { n += 1 }
        }
        return n
    }

    func start(station: String, title: String, since started: Date = Date()) {
        guard !on else { return }
        self.station = station
        name = title
        needNew = true
        writer.reset()
        saved = 0
        since = started
        on = true
    }

    func stop() {
        guard on else { return }
        on = false
        since = nil
        close()
    }

    /// The station names another song: it goes into a file of its own.
    func titled(_ title: String) {
        guard on, title != name else { return }
        name = title
        close()
    }

    /// Shazam's answer names the file being written, when the station did not.
    func recognized(_ song: String) {
        guard on, current?.title.isEmpty == true else { return }
        current?.title = song
        name = song
    }

    /// A piece of the sound, as it goes to the speaker.
    func feed(_ b: AVAudioPCMBuffer) {
        guard on else { return }
        if needNew || format != b.format {
            needNew = false
            let finished = finish()
            // The encoder needs the .m4a extension, while Library.scan skips dotfiles.
            let url = Self.folder.appendingPathComponent(".recording-" + UUID().uuidString).appendingPathExtension("m4a")
            let f = b.format
            current = Draft(url: url, filename: Self.fileName(name, station: station), station: station, openedTitle: name, title: name)
            format = f
            queue.async { [writer] in
                finished?()
                writer.open(url, format: f)
            }
        }
        let box = Box(b)
        queue.async { [writer] in writer.write(box.buffer) }
        if writer.failed {
            stop()
            toast(tr("Запись остановлена: не удалось записать файл"))
        }
    }

    private func close() {
        needNew = true
        guard let done = finish() else { return }
        queue.async { done() }
    }

    /// Closes the file on the queue before publishing it to the library.
    private func finish() -> (@Sendable () -> Void)? {
        guard let c = current else { return nil }
        current = nil
        format = nil
        let writer = writer
        return { [weak self] in
            let (url, seconds) = writer.close()
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.closed(c, url: url ?? c.url, seconds: seconds) }
            }
        }
    }

    private func closed(_ draft: Draft, url: URL, seconds: Double) {
        let fm = FileManager.default
        guard seconds >= Self.shortest else {
            try? fm.removeItem(at: url)
            return
        }
        let filename = draft.title == draft.openedTitle ? draft.filename : Self.fileName(draft.title, station: draft.station)
        do {
            // A move in the same folder makes the completed file visible in one step.
            try fm.moveItem(at: url, to: Self.freeURL(for: filename))
        } catch {
            toast(tr("Не удалось сохранить запись радио"))
            return
        }
        saved += 1
        onSaved?()
    }

    /// "Artist - Song" from the station, or "Station 2026-12-09 14.05" when it says nothing.
    nonisolated static func fileName(_ title: String, station: String, at date: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH.mm"
        let raw = title.trimmingCharacters(in: .whitespaces).isEmpty ? station + " " + f.string(from: date) : title
        let bad = CharacterSet(charactersIn: "/\\:?%*|\"<>").union(.controlCharacters).union(.newlines)
        let clean = raw.unicodeScalars.map { bad.contains($0) ? "_" : String($0) }.joined()
            .trimmingCharacters(in: CharacterSet(charactersIn: " ."))
        return String((clean.isEmpty ? "Radio" : clean).prefix(120))
    }

    /// The name in the folder, with " (2)" and so on when it is taken.
    nonisolated static func freeURL(for name: String) -> URL {
        let fm = FileManager.default
        try? fm.createDirectory(at: folder, withIntermediateDirectories: true)
        var url = folder.appendingPathComponent(name + ".m4a"), n = 2
        while fm.fileExists(atPath: url.path) {
            url = folder.appendingPathComponent(name + " (\(n)).m4a")
            n += 1
        }
        return url
    }

    private final class Box: @unchecked Sendable {
        let buffer: AVAudioPCMBuffer
        init(_ b: AVAudioPCMBuffer) { buffer = b }
    }

    /// The file itself; touched on the queue, except for the flag kept under the lock.
    private final class Writer: @unchecked Sendable {
        private var file: AVAudioFile?
        private var url: URL?
        private let lock = NSLock()
        private var _failed = false

        var failed: Bool { lock.withLock { _failed } }
        func reset() { lock.withLock { _failed = false } }

        func open(_ to: URL, format f: AVAudioFormat) {
            _ = close()
            let settings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: f.sampleRate,
                AVNumberOfChannelsKey: f.channelCount,
                AVEncoderBitRateKey: f.channelCount > 1 ? 192_000 : 96_000,
            ]
            do {
                try FileManager.default.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true)
                file = try AVAudioFile(forWriting: to, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
                url = to
            } catch {
                lock.withLock { _failed = true }
            }
        }

        func write(_ b: AVAudioPCMBuffer) {
            guard let file else { return }
            do { try file.write(from: b) } catch { lock.withLock { _failed = true } }
        }

        /// The file and its length in seconds.
        func close() -> (URL?, Double) {
            guard let file else { return (nil, 0) }
            let seconds = Double(file.length) / max(1, file.fileFormat.sampleRate)
            file.close()
            self.file = nil
            let u = url
            url = nil
            return (u, seconds)
        }
    }
}
