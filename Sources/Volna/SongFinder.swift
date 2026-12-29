import AVFoundation
import ShazamKit

/// «Recognise the song» for a song of the library, mostly the sound of a video, whose file says nothing.
/// Like on the radio, a fingerprint and not the sound goes to Apple, and only when the user asks.
@MainActor
enum SongFinder {
    enum Answer: Equatable { case song(artist: String, title: String), notFound, offline, failed(Int) }

    private static var looking = false

    #if DEBUG
    /// The self-test: this answer instead of Apple's.
    static var fake: Answer?
    #endif

    static func canRead(_ t: Track) -> Bool { t.cueStart == nil && !OggFile.handles(t.path) }

    static func find(_ id: UUID, _ library: Library) async {
        guard !looking, let t = library.track(id) else { return }
        guard let access = library.open(t) else { return toast(tr("Файл не открывается")) }
        looking = true
        defer { looking = false }
        toast(tr("Распознаю песню…"))
        let url = access.url
        let prints = await Task.detached(priority: .userInitiated) { signatures(url) }.value
        withExtendedLifetime(access) {}
        switch await ask(prints) {
        case .song(let artist, let title): name(t.id, artist, title, library)
        case .notFound: toast(tr("Песня не распознана"))
        case .offline: toast(tr("Не удалось распознать: нет связи"))
        case .failed(let code): toast(tr("Shazam не ответил (ошибка {})", "\(code)"))
        }
    }

    private static func ask(_ prints: [SHSignature]) async -> Answer {
        #if DEBUG
        if let fake { return prints.isEmpty ? .notFound : fake }
        #endif
        for p in prints {
            switch await SHSession().result(from: p) {
            case .match(let m):
                if let item = m.mediaItems.first, let title = item.title, !title.isEmpty { return .song(artist: item.artist ?? "", title: title) }
            case .noMatch: continue
            case .error(let error, _):
                let e = error as NSError
                return e.domain == NSURLErrorDomain ? .offline : .failed(e.code)
            }
        }
        return .notFound
    }

    private static func name(_ id: UUID, _ artist: String, _ title: String, _ library: Library) {
        guard let old = library.track(id) else { return }
        library.update(id) {
            $0.title = title
            $0.artist = artist
            // the name of the folder stood for the album
            if $0.edited != true, $0.album == $0.folder?.components(separatedBy: " / ").last { $0.album = "" }
            $0.edited = true
            $0.artTried = nil // the cover can be found now
        }
        library.saveNow()
        Toaster.shared.show([artist, title].filter { !$0.isEmpty }.joined(separator: " — "), action: tr("Отменить")) {
            library.update(id) {
                $0.title = old.title
                $0.artist = old.artist
                $0.album = old.album
                $0.edited = old.edited
            }
            library.saveNow()
        }
    }

    /// Ten seconds each, from the middle first: a video often begins with a voice or silence.
    nonisolated static func signatures(_ url: URL, length: Double = 10) -> [SHSignature] {
        guard let file = try? AVAudioFile(forReading: url) else { return [] }
        let rate = file.processingFormat.sampleRate, seconds = Double(file.length) / rate
        guard seconds >= 3 else { return [] }
        let last = max(0, seconds - length)
        var starts: [Double] = []
        for s in [last / 2, 0, last] where !starts.contains(where: { abs($0 - s) < 3 }) { starts.append(s) }
        return starts.compactMap { signature(file, from: $0, length: length) }
    }

    private nonisolated static func signature(_ file: AVAudioFile, from: Double, length: Double) -> SHSignature? {
        let format = file.processingFormat, frames = AVAudioFrameCount(length * format.sampleRate)
        file.framePosition = AVAudioFramePosition(from * format.sampleRate)
        guard let sound = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames), (try? file.read(into: sound, frameCount: frames)) != nil,
              sound.frameLength > 0,
              let target = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1),
              let converter = AVAudioConverter(from: format, to: target),
              let out = AVAudioPCMBuffer(pcmFormat: target, frameCapacity: AVAudioFrameCount(Double(sound.frameLength) * 44100 / format.sampleRate) + 1024)
        else { return nil }
        var given = false, error: NSError?
        converter.convert(to: out, error: &error) { _, status in
            status.pointee = given ? .endOfStream : .haveData
            defer { given = true }
            return given ? nil : sound
        }
        let generator = SHSignatureGenerator()
        guard error == nil, out.frameLength > 0, (try? generator.append(out, at: nil)) != nil else { return nil }
        return generator.signature()
    }
}
