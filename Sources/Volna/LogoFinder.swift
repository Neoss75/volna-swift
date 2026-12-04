import Foundation
import UIKit

/// Finds a picture for a station that has none: in the open Radio Browser directory by the link of its stream,
/// or the icon of the station's own site. Asked only for stations without a logo, once per station.
enum LogoFinder {
    private struct Entry: Decodable {
        var favicon: String?
        var homepage: String?
        var votes: Int?
    }

    static func request(_ url: URL, timeout: Double = 12) -> URLRequest {
        var r = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        r.setValue("Volna/1.0 (iPhone radio player)", forHTTPHeaderField: "User-Agent")
        return r
    }

    /// The sharpest picture found: the directory's and the site's icons are all measured, the biggest wins.
    /// Nothing under `minSide` pixels is taken: a blurry logo on a big screen is worse than the station's letter.
    static func find(stream: String, site: String?) async -> String? {
        var home = site.flatMap(web)
        var candidates: [URL] = []
        if let e = await directory(stream) {
            if let f = e.favicon.flatMap(web) { candidates.append(f) }
            home = e.homepage.flatMap(web) ?? home
        }
        if let home { candidates += await icons(of: home).filter { !candidates.contains($0) } }
        var best: (url: URL, side: Int)?
        for u in candidates.prefix(6) {
            guard let side = await sharpness(u), side >= minSide else { continue }
            if best == nil || side > best!.side { best = (u, side) }
            if side >= goodSide { break } // sharp enough for any screen
        }
        return best?.url.absoluteString
    }

    static let minSide = 120, goodSide = 256

    /// Only links to the internet; "kissfm.ua" without "https://" is a site too.
    static func web(_ s: String) -> URL? {
        var t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, !t.contains(" ") else { return nil }
        if !t.lowercased().hasPrefix("http") { t = "https://" + t }
        guard let u = URL(string: t), let host = u.host(), host.contains("."), host != "localhost" else { return nil }
        return u
    }

    private static func directory(_ stream: String) async -> Entry? {
        var c = URLComponents(string: "https://all.api.radio-browser.info/json/stations/byurl")!
        c.queryItems = [URLQueryItem(name: "url", value: stream)]
        guard let url = c.url,
              let (data, r) = try? await URLSession.shared.data(for: request(url)),
              (r as? HTTPURLResponse)?.statusCode == 200,
              let list = try? JSONDecoder().decode([Entry].self, from: data) else { return nil }
        // the most trusted entry with a picture, or else the one with a site
        let sorted = list.sorted { ($0.votes ?? 0) > ($1.votes ?? 0) }
        return sorted.first { !($0.favicon ?? "").isEmpty } ?? sorted.first { !($0.homepage ?? "").isEmpty }
    }

    /// The icons a site names in its page, the big ones first, then the usual places.
    static func icons(of home: URL) async -> [URL] {
        var found: [URL] = []
        if let (data, r) = try? await URLSession.shared.data(for: request(home)), (r as? HTTPURLResponse)?.statusCode == 200 {
            let page = String(decoding: data.prefix(400_000), as: UTF8.self)
            found = icons(in: page, base: r.url ?? home)
        }
        let root = URL(string: "/", relativeTo: home)?.absoluteURL ?? home
        for p in ["apple-touch-icon.png", "apple-touch-icon-precomposed.png"] {
            if let u = URL(string: p, relativeTo: root)?.absoluteURL, !found.contains(u) { found.append(u) }
        }
        return found
    }

    /// <link rel="apple-touch-icon" href="…"> and <link rel="icon" sizes="192x192" href="…">, the biggest first; SVG cannot be shown.
    static func icons(in page: String, base: URL) -> [URL] {
        var list: [(url: URL, score: Int)] = []
        let links = page.components(separatedBy: "<").filter { $0.lowercased().hasPrefix("link") }
        for l in links {
            let low = l.lowercased()
            guard let rel = attribute("rel", low), rel.contains("icon"), let href = attribute("href", l),
                  !href.lowercased().hasSuffix(".svg"), !href.hasPrefix("data:"),
                  let u = URL(string: href.replacingOccurrences(of: "&amp;", with: "&"), relativeTo: base)?.absoluteURL else { continue }
            let size = attribute("sizes", low).flatMap { Int($0.split(separator: "x").first ?? "") } ?? 0
            let score = (rel.contains("apple-touch") ? 1000 : 0) + size
            if !list.contains(where: { $0.url == u }) { list.append((u, score)) }
        }
        return list.sorted { $0.score > $1.score }.map(\.url)
    }

    private static func attribute(_ name: String, _ tag: String) -> String? {
        for q in ["\"", "'"] {
            guard let a = tag.range(of: name + "=" + q), let b = tag.range(of: q, range: a.upperBound..<tag.endIndex) else { continue }
            return String(tag[a.upperBound..<b.lowerBound]).trimmingCharacters(in: .whitespaces)
        }
        return nil
    }

    /// The shorter side of the picture in pixels, or nil when it does not open.
    private static func sharpness(_ u: URL) async -> Int? {
        guard let (data, r) = try? await URLSession.shared.data(for: request(u, timeout: 10)),
              (r as? HTTPURLResponse)?.statusCode == 200, data.count < 3_000_000, let i = UIImage(data: data) else { return nil }
        return Int(min(i.size.width * i.scale, i.size.height * i.scale))
    }
}
