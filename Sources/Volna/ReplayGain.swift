import Foundation

/// Loudness written into the file by another program (foobar2000, MusicBrainz Picard, loudgain…):
/// REPLAYGAIN_TRACK_GAIN and REPLAYGAIN_ALBUM_GAIN, or R128_TRACK_GAIN of Opus.
/// Kept in ReplayGain terms: decibels that bring the song to −18 LUFS.
struct ReplayGainTags: Sendable, Equatable {
    var track: Double?
    var album: Double?
    var trackPeak: Double?
    var albumPeak: Double?

    var isEmpty: Bool { track == nil && album == nil }

    mutating func fill(_ o: ReplayGainTags) {
        track = track ?? o.track
        album = album ?? o.album
        trackPeak = trackPeak ?? o.trackPeak
        albumPeak = albumPeak ?? o.albumPeak
    }
}

enum ReplayGain {
    /// The player aims at about −14 LUFS (see `Analysis`), ReplayGain at −18.
    static let toPlayer = 4.0

    /// "-6.48 dB", "+1.20 dB", "0.988" → the number.
    static func number(_ s: String?) -> Double? {
        guard let s else { return nil }
        let t = s.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        let digits = t.prefix { "+-.0123456789".contains($0) }
        guard let v = Double(digits), v.isFinite else { return nil }
        return v
    }

    /// From tags as "KEY" → "value", keys in capitals.
    static func from(_ tags: [String: String]) -> ReplayGainTags {
        var r = ReplayGainTags()
        r.track = number(tags["REPLAYGAIN_TRACK_GAIN"])
        r.album = number(tags["REPLAYGAIN_ALBUM_GAIN"])
        r.trackPeak = number(tags["REPLAYGAIN_TRACK_PEAK"])
        r.albumPeak = number(tags["REPLAYGAIN_ALBUM_PEAK"])
        // Opus: 1/256 dB towards −23 LUFS
        if r.track == nil, let q = tags["R128_TRACK_GAIN"].flatMap({ Int($0.trimmingCharacters(in: .whitespaces)) }) { r.track = Double(q) / 256 + 5 }
        if r.album == nil, let q = tags["R128_ALBUM_GAIN"].flatMap({ Int($0.trimmingCharacters(in: .whitespaces)) }) { r.album = Double(q) / 256 + 5 }
        if let t = r.track, abs(t) > 40 { r.track = nil }
        if let a = r.album, abs(a) > 40 { r.album = nil }
        return r
    }

    /// The tags of FLAC (Vorbis comments) and of MP3 (ID3v2 TXXX), read straight from the file.
    static func read(_ url: URL) -> ReplayGainTags {
        guard let h = try? FileHandle(forReadingFrom: url) else { return ReplayGainTags() }
        defer { try? h.close() }
        guard let head = try? h.read(upToCount: 10), head.count == 10 else { return ReplayGainTags() }
        let b = [UInt8](head)
        if b[0] == 0x49, b[1] == 0x44, b[2] == 0x33 { // "ID3"
            let size = Int(b[6] & 127) << 21 | Int(b[7] & 127) << 14 | Int(b[8] & 127) << 7 | Int(b[9] & 127)
            guard size > 0, size < 32_000_000, let body = try? h.read(upToCount: size) else { return ReplayGainTags() }
            return from(id3(b + [UInt8](body)))
        }
        if b[0] == 0x66, b[1] == 0x4C, b[2] == 0x61, b[3] == 0x43 { // "fLaC"
            var at: UInt64 = 4
            for _ in 0..<64 {
                try? h.seek(toOffset: at)
                guard let x = try? h.read(upToCount: 4), x.count == 4 else { break }
                let k = [UInt8](x), last = k[0] & 0x80 != 0, size = Int(k[1]) << 16 | Int(k[2]) << 8 | Int(k[3])
                if k[0] & 0x7F == 4 {
                    guard let block = try? h.read(upToCount: size) else { break }
                    return from(OggTags.parse(block, skip: 0))
                }
                if last { break }
                at += 4 + UInt64(size)
            }
        }
        return ReplayGainTags()
    }

    /// The user texts (TXXX) of an ID3v2.3 or 2.4 tag, the whole tag with its header.
    /// With `texts` the text frames come too, under their names (TIT2, TPE1…).
    static func id3(_ b: [UInt8], texts: Bool = false) -> [String: String] {
        guard b.count > 10, b[0] == 0x49, b[1] == 0x44, b[2] == 0x33, b[3] == 3 || b[3] == 4 else { return [:] }
        let v4 = b[3] == 4
        func be(_ o: Int) -> Int { Int(b[o]) << 24 | Int(b[o + 1]) << 16 | Int(b[o + 2]) << 8 | Int(b[o + 3]) }
        func safe(_ o: Int) -> Int { Int(b[o] & 127) << 21 | Int(b[o + 1] & 127) << 14 | Int(b[o + 2] & 127) << 7 | Int(b[o + 3] & 127) }
        var o = 10
        if b[5] & 0x40 != 0, o + 4 <= b.count { o += v4 ? safe(o) : be(o) + 4 } // extended header
        var out: [String: String] = [:]
        while o + 10 <= b.count {
            guard b[o] != 0 else { break } // padding
            let id = String(decoding: b[o..<(o + 4)], as: UTF8.self), size = v4 ? safe(o + 4) : be(o + 4)
            let start = o + 10, end = start + size
            guard size > 0, end <= b.count else { break }
            if id == "TXXX", size > 1 {
                let parts = strings(Array(b[(start + 1)..<end]), encoding: b[start])
                if parts.count >= 2 { out[parts[0].uppercased()] = parts[1] }
            } else if texts, id.hasPrefix("T"), size > 1, out[id] == nil {
                if let first = strings(Array(b[(start + 1)..<end]), encoding: b[start]).first { out[id] = first }
            }
            o = end
        }
        return out
    }

    /// The texts of a frame, split at their ends.
    private static func strings(_ b: [UInt8], encoding: UInt8) -> [String] {
        var out: [String] = [], cur: [UInt8] = []
        let wide = encoding == 1 || encoding == 2
        var i = 0
        while i < b.count {
            if wide {
                guard i + 1 < b.count else { break }
                if b[i] == 0, b[i + 1] == 0 {
                    out.append(text(cur, encoding))
                    cur = []
                } else {
                    cur += [b[i], b[i + 1]]
                }
                i += 2
            } else {
                if b[i] == 0 {
                    out.append(text(cur, encoding))
                    cur = []
                } else {
                    cur.append(b[i])
                }
                i += 1
            }
        }
        if !cur.isEmpty { out.append(text(cur, encoding)) }
        return out.map { $0.trimmingCharacters(in: .whitespaces) }
    }

    private static func text(_ b: [UInt8], _ encoding: UInt8) -> String {
        let d = Data(b)
        switch encoding {
        case 1: return String(data: d, encoding: .utf16) ?? ""
        case 2: return String(data: d, encoding: .utf16BigEndian) ?? ""
        case 3: return String(decoding: d, as: UTF8.self)
        default: return String(data: d, encoding: .isoLatin1) ?? ""
        }
    }

    /// The correction the player applies to the song, in its own terms; nil = the tags say nothing for this mode.
    static func gain(_ t: Track, album: Bool) -> Double? {
        let g = album ? (t.rgAlbum ?? t.rgTrack) : t.rgTrack
        guard let g else { return nil }
        var v = g + toPlayer
        // not above what the loudest moment allows, with the same room as the player's own measurement
        let peak = album && t.rgAlbum != nil ? (t.rgAlbumPeak ?? t.rgPeak) : t.rgPeak
        if let peak, peak > 0 { v = min(v, 20 * log10(1.12 / peak)) }
        return (min(8, max(-12, v)) * 10).rounded() / 10
    }
}
