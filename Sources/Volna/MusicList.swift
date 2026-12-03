import Foundation

/// A playlist made on a computer or in another player: .m3u, .m3u8, .pls, .wpl or .xspf.
/// Its lines point at files by their place on that computer; the songs are found among the ones already in the player.
enum MusicList {
    static let extensions: Set<String> = ["m3u", "m3u8", "pls", "wpl", "xspf"]

    struct Entry: Equatable {
        /// The file as the list names it, with "/" between folders.
        var path: String
        /// "Artist - Title" from #EXTINF or Title= when the list has it.
        var title: String?
    }

    static func parse(_ text: String) -> [Entry] {
        let low = text.lowercased()
        if low.contains("<media") { return xml(text, #"<media\b[^>]*?\bsrc\s*=\s*["']([^"']*)["']"#) }
        if low.contains("<location>") { return xml(text, #"<location>\s*([^<]*?)\s*</location>"#) }
        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if lines.first?.lowercased() == "[playlist]" { return pls(lines) }
        var out: [Entry] = [], title: String?
        for l in lines {
            if l.hasPrefix("#") {
                if l.uppercased().hasPrefix("#EXTINF"), let comma = l.firstIndex(of: ",") {
                    let t = l[l.index(after: comma)...].trimmingCharacters(in: .whitespaces)
                    title = t.isEmpty ? nil : t
                }
                continue
            }
            out.append(Entry(path: tidy(l), title: title))
            title = nil
        }
        return out
    }

    /// A list of radio stations rather than of songs: most of its lines are links to the internet.
    static func isRadio(_ text: String) -> Bool {
        let all = parse(text)
        guard !all.isEmpty else { return false }
        let links = all.filter { StationList.link($0.path) != nil }.count
        return links * 2 > all.count
    }

    private static func pls(_ lines: [String]) -> [Entry] {
        var files: [Int: String] = [:], titles: [Int: String] = [:]
        for l in lines {
            guard let eq = l.firstIndex(of: "=") else { continue }
            let key = l[..<eq].lowercased().trimmingCharacters(in: .whitespaces), value = String(l[l.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            if key.hasPrefix("file"), let n = Int(key.dropFirst(4)) { files[n] = value }
            else if key.hasPrefix("title"), let n = Int(key.dropFirst(5)), !value.isEmpty { titles[n] = value }
        }
        return files.keys.sorted().map { Entry(path: tidy(files[$0] ?? ""), title: titles[$0]) }
    }

    private static func xml(_ text: String, _ pattern: String) -> [Entry] {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        let ns = text as NSString
        return re.matches(in: text, range: NSRange(location: 0, length: ns.length)).compactMap { m in
            let raw = ns.substring(with: m.range(at: 1))
            let s = raw.replacingOccurrences(of: "&lt;", with: "<").replacingOccurrences(of: "&gt;", with: ">")
                .replacingOccurrences(of: "&quot;", with: "\"").replacingOccurrences(of: "&apos;", with: "'").replacingOccurrences(of: "&amp;", with: "&")
            let p = tidy(s)
            return p.isEmpty ? nil : Entry(path: p)
        }
    }

    /// "file:///C:/Music/a%20b.flac" and "C:\Music\a b.flac" both become "C:/Music/a b.flac".
    static func tidy(_ s: String) -> String {
        var t = s.trimmingCharacters(in: .whitespaces)
        if t.lowercased().hasPrefix("file:") {
            t = String(t.dropFirst(5))
            while t.hasPrefix("/") { t.removeFirst() }
            t = "/" + t
            if t.count > 2, t.dropFirst().dropFirst().hasPrefix(":") { t.removeFirst() } // "/C:/…"
            t = t.removingPercentEncoding ?? t
        }
        return t.replacingOccurrences(of: "\\", with: "/")
    }

    private static func parts(_ path: String) -> [String] {
        path.lowercased().split(separator: "/").map(String.init).filter { $0 != "." && $0 != ".." && !$0.isEmpty }
    }

    /// The songs of the player the entries point at, in the list's order, and how many entries were not found.
    /// A file is known by its name; when several files share it, the one whose folders match more wins.
    /// Entries naming no known file are tried by "Artist - Title".
    static func match(_ entries: [Entry], in tracks: [Track]) -> (ids: [UUID], missing: Int) {
        var byName: [String: [Track]] = [:], bySong: [String: [Track]] = [:]
        for t in tracks {
            byName[t.fileName.lowercased(), default: []].append(t)
            bySong[SongReading.normal(t.artist) + "|" + SongReading.normal(t.title), default: []].append(t)
        }
        var ids: [UUID] = [], missing = 0
        for e in entries {
            let want = parts(e.path)
            if let name = want.last, let same = byName[name], !same.isEmpty {
                func shared(_ t: Track) -> Int { zip(parts(t.path).reversed(), want.reversed()).prefix { $0 == $1 }.count }
                let best = same.max { shared($0) < shared($1) }!
                // one long file cut by .cue: all its songs
                ids += same.filter { $0.path == best.path }.sorted { ($0.cueStart ?? 0) < ($1.cueStart ?? 0) }.map(\.id)
                continue
            }
            let words = e.title ?? ((want.last ?? "") as NSString).deletingPathExtension
            let guess = TagCleaner.split(fileName: words + ".x")
            if let t = bySong[SongReading.normal(guess.artist) + "|" + SongReading.normal(guess.title)]?.first {
                ids.append(t.id)
            } else {
                missing += 1
            }
        }
        return (ids, missing)
    }
}
