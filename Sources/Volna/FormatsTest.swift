#if DEBUG
import AVFoundation
import Foundation

extension Demo {
    /// WavPack, Monkey's Audio, Musepack and TTA files made on the check machine from one WAV
    /// (scripts/simulator.sh): their tags and length, and the decoded sound against the WAV itself.
    static func formatsTest(_ library: Library, _ player: Player, _ check: (String, Bool, String) -> Void, _ wait: (Double) async -> Void) async {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        guard let ref = try? AVAudioFile(forReading: docs.appendingPathComponent("Формат.wav")),
              let refBuf = AVAudioPCMBuffer(pcmFormat: ref.processingFormat, frameCapacity: AVAudioFrameCount(ref.length)),
              (try? ref.read(into: refBuf)) != nil, let want = refBuf.floatChannelData else {
            return check("formats: the WAV to compare with", false, "missing")
        }
        let n = Int(refBuf.frameLength)
        for (ext, kind, lossless) in [("wv", "WV", true), ("ape", "APE", true), ("tta", "TTA", true), ("mpc", "MPC", false)] {
            let url = docs.appendingPathComponent("Формат." + ext)
            guard FileManager.default.fileExists(atPath: url.path) else {
                check("formats: \(kind) file", false, "the check machine could not make it")
                continue
            }
            let m = MetadataReader.header(of: url) // only must not crash on a format it does not know
            _ = m
            let meta = MoreFormats.meta(url)
            check("formats: \(kind) facts", meta?.header.ext == kind && meta?.header.sampleRate == 44100 && abs((meta?.duration ?? 0) - 3) < 0.06,
                  "\(meta?.header.ext ?? "-") \(meta?.header.sampleRate ?? 0) \(meta?.duration ?? 0)")
            check("formats: \(kind) tags", meta?.title == "Формат " + kind && meta?.artist == "Волна", "\(meta?.title ?? "-") \(meta?.artist ?? "-")")
            let t0 = Date()
            guard let decoded = try? OggFile.playable(url, id: UUID()), let file = try? AVAudioFile(forReading: decoded),
                  let b = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
                  (try? file.read(into: b)) != nil, let got = b.floatChannelData else {
                check("formats: \(kind) decoded", false, "could not decode")
                continue
            }
            let seconds = Date().timeIntervalSince(t0)
            let len = Int(b.frameLength), same = min(len, n)
            if lossless {
                var worst: Float = 0
                for c in 0..<2 { for i in 0..<same { worst = max(worst, abs(got[c][i] - want[c][i])) } }
                check("formats: \(kind) bit for bit", len == n && worst < 1e-6, "\(len) of \(n), off by \(worst), \(String(format: "%.2f", seconds)) s")
            } else {
                // a lossy file: the same length and about the same loudness
                func rms(_ p: UnsafeMutablePointer<Float>, _ k: Int) -> Float { (0..<k).reduce(Float(0)) { $0 + p[$1] * p[$1] } / Float(max(k, 1)) }
                let ratio = rms(got[0], same) / max(rms(want[0], same), 1e-9)
                check("formats: \(kind) sound", abs(len - n) < 4410 && ratio > 0.5 && ratio < 2, "\(len) of \(n), loudness ×\(ratio)")
            }
        }

        // a file cut in half is not taken for a short song
        for ext in ["wv", "ape", "tta"] {
            let url = docs.appendingPathComponent("Формат." + ext)
            guard let d = try? Data(contentsOf: url) else { continue }
            let cut = FileManager.default.temporaryDirectory.appendingPathComponent("Половина." + ext)
            try? d.prefix(d.count / 2).write(to: cut)
            let decoded = try? OggFile.playable(cut, id: UUID())
            check("formats: half a \(ext.uppercased()) file is refused", decoded == nil, decoded?.lastPathComponent ?? "")
        }
        var bad = [UInt8](Data("TTA1".utf8)) + [1, 0, 2, 0, 16, 0]
        bad += [0x00, 0x00, 0x00, 0x7F] + [0x10, 0x00, 0x00, 0x00] + [0, 0, 0, 0] // a rate of two billion
        check("formats: an absurd TTA header", TTADecoder.headerForTest(bad) == nil, "")

        // added to the library and played like any song
        let tta = docs.appendingPathComponent("Формат.tta")
        if FileManager.default.fileExists(atPath: tta.path) {
            await library.add(urls: [tta])
            if let t = library.tracks.first(where: { $0.fileName == "Формат.tta" }) {
                check("formats: TTA in the library", t.kind == "TTA" && t.isLossless && t.bits == 16 && t.title == "Формат TTA", t.formatLine)
                player.play(t.id, from: [t.id])
                await wait(2.5)
                check("formats: TTA plays", player.isPlaying && player.position > 0.5, String(format: "%.2f", player.position))
                player.pause()
                library.remove([t.id])
            }
        }
    }
}
#endif
