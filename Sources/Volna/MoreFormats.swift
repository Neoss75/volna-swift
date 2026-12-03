import AVFoundation

/// WavPack, Monkey's Audio, Musepack and TTA. iOS opens none of them, so like Ogg a song is decoded once
/// into the cache (Apple Lossless) and played from there. WavPack, APE and Musepack use their authors' decoders
/// (Sources/Codecs, BSD licences); TTA is small enough to be decoded here.
enum MoreFormats {
    static let extensions: Set<String> = ["wv", "ape", "mpc", "mp+", "mpp", "tta"]

    static func handles(_ path: String) -> Bool { extensions.contains((path as NSString).pathExtension.lowercased()) }

    private static func kind(_ url: URL) -> Int32? {
        switch url.pathExtension.lowercased() {
        case "wv": Int32(VOLNA_WAVPACK)
        case "ape": Int32(VOLNA_APE)
        case "mpc", "mp+", "mpp": Int32(VOLNA_MUSEPACK)
        default: nil
        }
    }

    /// Rate, channels, bits and length without decoding.
    struct Facts {
        var rate: Double
        var channels: Int
        var bits: Int
        var frames: Int
    }

    static func facts(_ url: URL) -> Facts? {
        if url.pathExtension.lowercased() == "tta" {
            guard let h = TTADecoder.header(url) else { return nil }
            return Facts(rate: Double(h.rate), channels: h.channels, bits: h.bits, frames: h.frames)
        }
        guard let k = kind(url) else { return nil }
        var info = VolnaSoundInfo()
        guard let s = volna_sound_open(k, url.path, &info) else { return nil }
        volna_sound_close(s)
        return Facts(rate: Double(info.rate), channels: Int(info.channels), bits: Int(info.bits), frames: Int(info.frames))
    }

    /// Tags, length and cover the same way MetadataReader gives them for other files.
    static func meta(_ url: URL) -> TrackMeta? {
        guard let f = facts(url), f.rate > 0 else { return nil }
        var m = TrackMeta()
        let tags = APETag.read(url).merging(ID3Text.read(url)) { a, _ in a }
        func tag(_ keys: String...) -> String? {
            for k in keys { if let v = tags[k]?.trimmingCharacters(in: .whitespacesAndNewlines), !v.isEmpty { return v } }
            return nil
        }
        m.title = tag("TITLE", "TIT2")
        m.artist = tag("ARTIST", "TPE1", "ALBUM ARTIST", "ALBUMARTIST", "TPE2")
        m.album = tag("ALBUM", "TALB")
        m.trackNo = tag("TRACK", "TRACKNUMBER", "TRCK").flatMap { Int($0.prefix { $0.isNumber }) }
        if m.trackNo == 0 { m.trackNo = nil }
        m.genre = GenreEQ.name(tag("GENRE", "TCON"))
        m.lyrics = tag("LYRICS", "UNSYNCEDLYRICS")
        m.replayGain = ReplayGain.from(tags)
        m.artwork = APETag.cover(url).flatMap { MetadataReader.downscale($0) }
        m.duration = f.frames > 0 ? Double(f.frames) / f.rate : 0
        let ext = url.pathExtension.lowercased()
        m.header.ext = ["wv": "WV", "ape": "APE", "tta": "TTA"][ext] ?? "MPC"
        m.header.size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
        m.header.sampleRate = f.rate
        m.header.bits = f.bits > 0 ? f.bits : nil
        if m.duration > 0 { m.header.kbps = (Double(m.header.size) * 8 / m.duration / 1000).rounded() }
        m.header.vbr = m.header.ext == "MPC"
        return m
    }

    enum Failure: LocalizedError {
        case unreadable
        var errorDescription: String? { tr("не удалось разобрать файл") }
    }

    /// The whole song into an Apple Lossless file.
    static func decode(_ url: URL, to dest: URL) throws {
        let tmp = dest.deletingLastPathComponent().appendingPathComponent(UUID().uuidString + ".caf")
        var out: AVAudioFile?
        var written = 0, expected = 0
        func write(_ samples: UnsafePointer<Float>, frames: Int, rate: Double, channels: Int, bits: Int) throws {
            guard frames > 0 else { return }
            if out == nil {
                let layout = AVAudioChannelLayout(layoutTag: channels == 1 ? kAudioChannelLayoutTag_Mono
                                                    : channels == 2 ? kAudioChannelLayoutTag_Stereo : kAudioChannelLayoutTag_DiscreteInOrder | AudioChannelLayoutTag(channels))
                guard layout != nil else { throw Failure.unreadable }
                let hint = bits >= 32 ? 32 : bits >= 24 ? 24 : bits >= 20 ? 20 : 16
                let settings: [String: Any] = [AVFormatIDKey: kAudioFormatAppleLossless, AVSampleRateKey: rate,
                                               AVNumberOfChannelsKey: channels, AVEncoderBitDepthHintKey: hint]
                out = try AVAudioFile(forWriting: tmp, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false)
            }
            guard let file = out, let b = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(frames)),
                  let ch = b.floatChannelData else { throw Failure.unreadable }
            b.frameLength = AVAudioFrameCount(frames)
            let n = Int(file.processingFormat.channelCount)
            for c in 0..<min(n, channels) {
                let dst = ch[c]
                for i in 0..<frames { dst[i] = samples[i * channels + c] }
            }
            try file.write(from: b)
            written += frames
        }
        do {
            if url.pathExtension.lowercased() == "tta" {
                let d = try TTADecoder(url)
                expected = d.length
                try d.run { p, n in try write(p, frames: n, rate: Double(d.rate), channels: d.channels, bits: d.bits) }
            } else {
                guard let k = kind(url) else { throw Failure.unreadable }
                var info = VolnaSoundInfo()
                guard let s = volna_sound_open(k, url.path, &info) else { throw Failure.unreadable }
                defer { volna_sound_close(s) }
                expected = Int(info.frames)
                let ch = Int(info.channels), step = 8192
                var buf = [Float](repeating: 0, count: step * ch)
                while true {
                    let n = buf.withUnsafeMutableBufferPointer { Int(volna_sound_read(s, $0.baseAddress, Int32(step))) }
                    if n <= 0 { break }
                    try buf.withUnsafeBufferPointer { try write($0.baseAddress!, frames: n, rate: Double(info.rate), channels: ch, bits: Int(info.bits)) }
                }
            }
        } catch {
            out = nil
            try? FileManager.default.removeItem(at: tmp)
            throw error
        }
        out = nil // closes the file
        // a decoder may stop early on a damaged file as if it had ended: such a cut copy must not stay in the cache
        guard written > 0, expected <= 0 || written >= expected * 9 / 10 else {
            try? FileManager.default.removeItem(at: tmp)
            throw Failure.unreadable
        }
        try? FileManager.default.removeItem(at: dest)
        try FileManager.default.moveItem(at: tmp, to: dest)
    }
}

/// The True Audio format (.tta, version 1): adaptive Rice codes, an adaptive filter and a fixed predictor per channel,
/// all of it started anew in every frame of about a second.
final class TTADecoder {
    struct Header {
        var channels: Int
        var bits: Int
        var rate: Int
        var frames: Int
        /// Where the header begins: an ID3v2 tag may come first.
        var start: Int
    }

    let channels: Int
    let bits: Int
    let rate: Int
    private let total: Int
    /// Samples of one channel, as the header says.
    var length: Int { total }
    private let data: Data
    private let tableAt: Int

    static func header(_ url: URL) -> Header? {
        guard let h = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? h.close() }
        guard let first = try? h.read(upToCount: 10), first.count == 10 else { return nil }
        var start = 0
        let f = [UInt8](first)
        if f[0] == 0x49, f[1] == 0x44, f[2] == 0x33 {
            start = 10 + (Int(f[6] & 127) << 21 | Int(f[7] & 127) << 14 | Int(f[8] & 127) << 7 | Int(f[9] & 127)) + (f[5] & 0x10 != 0 ? 10 : 0)
        }
        try? h.seek(toOffset: UInt64(start))
        guard let d = try? h.read(upToCount: 22), d.count == 22 else { return nil }
        return parse([UInt8](d), start: start)
    }

    #if DEBUG
    static func headerForTest(_ b: [UInt8]) -> Header? { parse(b, start: 0) }
    #endif

    private static func parse(_ b: [UInt8], start: Int) -> Header? {
        guard b.count >= 22, b[0] == 0x54, b[1] == 0x54, b[2] == 0x41, b[3] == 0x31 else { return nil } // "TTA1"
        func u16(_ o: Int) -> Int { Int(b[o]) | Int(b[o + 1]) << 8 }
        func u32(_ o: Int) -> Int { u16(o) | u16(o + 2) << 16 }
        let format = u16(4), channels = u16(6), bits = u16(8), rate = u32(10), frames = u32(14)
        // a damaged header must not make the decoder ask for gigabytes
        guard format == 1, (1...8).contains(channels), (8...24).contains(bits), (1000...768_000).contains(rate), frames > 0,
              frames < rate * 60 * 60 * 24 else { return nil }
        return Header(channels: channels, bits: bits, rate: rate, frames: frames, start: start)
    }

    init(_ url: URL) throws {
        data = try Data(contentsOf: url, options: .mappedIfSafe)
        guard let h = Self.header(url) else { throw MoreFormats.Failure.unreadable }
        channels = h.channels
        bits = h.bits
        rate = h.rate
        total = h.frames
        tableAt = h.start + 22
    }

    /// Hands out the sound frame by frame, as interleaved samples between -1 and 1.
    func run(_ take: (UnsafePointer<Float>, Int) throws -> Void) throws {
        let frameLength = rate * 256 / 245
        let count = total / frameLength + (total % frameLength != 0 ? 1 : 0)
        guard count > 0 else { throw MoreFormats.Failure.unreadable }
        let bytes = [UInt8](data)
        func u32(_ o: Int) -> Int { Int(bytes[o]) | Int(bytes[o + 1]) << 8 | Int(bytes[o + 2]) << 16 | Int(bytes[o + 3]) << 24 }
        guard tableAt + count * 4 + 4 <= bytes.count else { throw MoreFormats.Failure.unreadable }
        var at = tableAt + count * 4 + 4
        let width = (bits + 7) / 8
        let shift = [10, 9, 10, 12][width - 1]
        let scale = 1 / Float(1 << (bits - 1))
        var ints = [Int32](repeating: 0, count: frameLength * channels)
        var out = [Float](repeating: 0, count: frameLength * channels)
        var states = [TTAChannel](repeating: TTAChannel(shift: Int32(shift)), count: channels)
        for f in 0..<count {
            let size = u32(tableAt + f * 4)
            let length = f == count - 1 && total % frameLength != 0 ? total % frameLength : frameLength
            // a frame is never bigger than its samples written plainly, with some room
            guard size > 4, size <= length * channels * 4 + 1024, at + size <= bytes.count else { throw MoreFormats.Failure.unreadable }
            for c in 0..<channels { states[c] = TTAChannel(shift: Int32(shift)) }
            try bytes.withUnsafeBufferPointer { all in
                var r = BitReader(all, from: at, to: at + size - 4) // the frame's CRC is left out
                for i in 0..<length {
                    for c in 0..<channels {
                        var v = try states[c].next(&r)
                        // the fixed prediction
                        let p = states[c].predicted
                        switch width {
                        case 1: v &+= Self.pred(p, 4)
                        case 2, 3: v &+= Self.pred(p, 5)
                        default: v &+= p
                        }
                        states[c].predicted = v
                        ints[i * channels + c] = v
                    }
                    if channels > 1 {
                        // the channels were stored as differences
                        let base = i * channels
                        ints[base + channels - 1] &+= ints[base + channels - 2] / 2
                        var k = channels - 2
                        while k >= 0 {
                            ints[base + k] = ints[base + k + 1] &- ints[base + k]
                            k -= 1
                        }
                    }
                }
            }
            for i in 0..<(length * channels) { out[i] = Float(ints[i]) * scale }
            try out.withUnsafeBufferPointer { try take($0.baseAddress!, length) }
            at += size
        }
    }

    private static func pred(_ x: Int32, _ k: UInt64) -> Int32 {
        let u = UInt64(bitPattern: Int64(x))
        return Int32(truncatingIfNeeded: ((u << k) &- u) >> k)
    }
}

/// Reads bits from the lowest of each byte up, as TTA writes them.
struct BitReader {
    private let b: UnsafeBufferPointer<UInt8>
    private var pos: Int
    private let end: Int

    init(_ b: UnsafeBufferPointer<UInt8>, from: Int, to: Int) {
        self.b = b
        pos = from * 8
        end = to * 8
    }

    mutating func bit() throws -> UInt32 {
        guard pos < end else { throw MoreFormats.Failure.unreadable }
        let v = UInt32(b[pos >> 3] >> UInt8(pos & 7)) & 1
        pos += 1
        return v
    }

    mutating func bits(_ k: Int) throws -> UInt32 {
        var v: UInt32 = 0
        for i in 0..<k { v |= try bit() << UInt32(i) }
        return v
    }
}

/// What one channel of TTA remembers inside a frame.
struct TTAChannel {
    // Rice codes
    var k0: Int = 10, k1: Int = 10
    var sum0: UInt32 = 1 << 14, sum1: UInt32 = 1 << 14
    // the adaptive filter: eight numbers each, kept in vector registers
    var qm = SIMD8<Int32>()
    var dx = SIMD8<Int32>()
    var dl = SIMD8<Int32>()
    var error: Int32 = 0
    let shift: Int32
    let round: Int32
    var predicted: Int32 = 0

    init(shift: Int32) {
        self.shift = shift
        round = 1 << (shift - 1)
    }

    private static func s16(_ k: Int) -> UInt32 { k + 4 < 32 ? 1 << UInt32(k + 4) : UInt32.max }

    /// The next value of this channel, through the Rice code and the filter.
    mutating func next(_ r: inout BitReader) throws -> Int32 {
        var unary: UInt32 = 0
        while try r.bit() == 1 {
            unary += 1
            if unary > 1 << 20 { throw MoreFormats.Failure.unreadable }
        }
        var value: UInt32
        let deep = unary > 0
        let k: Int
        if deep {
            k = k1
            unary -= 1
        } else {
            k = k0
        }
        if k > 0 {
            let low = try r.bits(k)
            value = (unary << UInt32(k)) &+ low
        } else {
            value = unary
        }
        if deep {
            sum1 = sum1 &+ value &- (sum1 >> 4)
            if k1 > 0, sum1 < Self.s16(k1) { k1 -= 1 } else if sum1 > Self.s16(k1 + 1) { k1 += 1 }
            value = value &+ (1 << UInt32(k0))
        }
        sum0 = sum0 &+ value &- (sum0 >> 4)
        if k0 > 0, sum0 < Self.s16(k0) { k0 -= 1 } else if sum0 > Self.s16(k0 + 1) { k0 += 1 }
        // 0, 1, -1, 2, -2…
        var v = Int32(bitPattern: 1 &+ ((value >> 1) ^ ((value & 1) &- 1)))
        filter(&v)
        return v
    }

    private mutating func filter(_ v: inout Int32) {
        if error < 0 {
            qm &-= dx
        } else if error > 0 {
            qm &+= dx
        }
        let sum = round &+ (dl &* qm).wrappedSum()
        let high = dl &>> 30
        dx = SIMD8(dx[1], dx[2], dx[3], dx[4],
                   high[4] | 1, (high[5] | 2) & ~1, (high[6] | 2) & ~1, (high[7] | 4) & ~3)
        dl = SIMD8(dl[1], dl[2], dl[3], dl[4], dl[4], dl[5], dl[6], dl[7])
        error = v
        v &+= sum >> shift
        dl[4] = 0 &- dl[5]
        dl[5] = 0 &- dl[6]
        dl[6] = v &- dl[7]
        dl[7] = v
        dl[5] &+= dl[6]
        dl[4] &+= dl[5]
    }
}

/// APEv2 tags at the end of the file, used by WavPack, Monkey's Audio, Musepack and TTA.
enum APETag {
    /// Keys in capitals; text items only.
    static func read(_ url: URL) -> [String: String] {
        var out: [String: String] = [:]
        items(url) { key, value, binary in
            if !binary, let s = String(data: value, encoding: .utf8) { out[key.uppercased()] = s }
        }
        return out
    }

    /// "Cover Art (Front)": a file name, a zero, the picture.
    static func cover(_ url: URL) -> Data? {
        var found: Data?
        items(url) { key, value, binary in
            guard found == nil, binary, key.lowercased().hasPrefix("cover art"), let z = value.firstIndex(of: 0) else { return }
            found = value[value.index(after: z)...]
        }
        return found
    }

    private static func items(_ url: URL, _ each: (String, Data, Bool) -> Void) {
        guard let h = try? FileHandle(forReadingFrom: url), let size = try? h.seekToEnd() else { return }
        defer { try? h.close() }
        // the footer is the last 32 bytes, or comes right before an ID3v1 tag
        for end in [size, size >= 128 ? size - 128 : 0] where end >= 32 {
            try? h.seek(toOffset: end - 32)
            guard let f = try? h.read(upToCount: 32), f.count == 32, f.prefix(8) == Data("APETAGEX".utf8) else { continue }
            let b = [UInt8](f)
            func u32(_ o: Int) -> Int { Int(b[o]) | Int(b[o + 1]) << 8 | Int(b[o + 2]) << 16 | Int(b[o + 3]) << 24 }
            let tagSize = u32(12), count = u32(16)
            guard tagSize >= 32, tagSize < 20_000_000, UInt64(tagSize) <= end else { return }
            try? h.seek(toOffset: end - UInt64(tagSize))
            guard let body = try? h.read(upToCount: tagSize - 32) else { return }
            let d = [UInt8](body)
            var o = 0
            for _ in 0..<min(count, 1000) {
                guard o + 8 < d.count else { break }
                let len = Int(d[o]) | Int(d[o + 1]) << 8 | Int(d[o + 2]) << 16 | Int(d[o + 3]) << 24
                let flags = Int(d[o + 4])
                var k = o + 8
                while k < d.count, d[k] != 0 { k += 1 }
                guard k < d.count, k + 1 + len <= d.count else { break }
                let key = String(decoding: d[(o + 8)..<k], as: UTF8.self)
                each(key, Data(d[(k + 1)..<(k + 1 + len)]), (flags >> 1) & 3 == 1)
                o = k + 1 + len
            }
            return
        }
    }
}

/// The text frames of an ID3v2 tag at the start of a file (TIT2, TPE1…), for formats AVFoundation does not read.
enum ID3Text {
    static func read(_ url: URL) -> [String: String] {
        guard let h = try? FileHandle(forReadingFrom: url) else { return [:] }
        defer { try? h.close() }
        guard let head = try? h.read(upToCount: 10), head.count == 10 else { return [:] }
        let b = [UInt8](head)
        guard b[0] == 0x49, b[1] == 0x44, b[2] == 0x33 else { return [:] }
        let size = Int(b[6] & 127) << 21 | Int(b[7] & 127) << 14 | Int(b[8] & 127) << 7 | Int(b[9] & 127)
        guard size > 0, size < 32_000_000, let body = try? h.read(upToCount: size) else { return [:] }
        return ReplayGain.id3(b + [UInt8](body), texts: true)
    }
}
