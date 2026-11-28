import Foundation

/// Ready lists of stations by country and by genre: github.com/AlonDrilich/radio-playlists (CC0),
/// built every week from the Radio Browser directory. Asked only when the catalog is opened.
enum RadioCatalog {
    static let index = URL(string: "https://raw.githubusercontent.com/AlonDrilich/radio-playlists/main/index.json")!

    struct Entry: Codable, Identifiable, Equatable {
        var type: String
        var id: String
        var name: String
        var flag: String?
        var stations: Int
        var url: String

        var isCountry: Bool { type == "country" }

        /// The name in the language of the app: countries by the system's own names, some genres translated.
        var title: String {
            if isCountry { return Lang.current.locale.localizedString(forRegionCode: id.uppercased()) ?? name }
            if Lang.current != .en, let t = RadioCatalog.genres[id] { return t }
            return name
        }

        /// The name of the group its stations go to.
        var group: String { isCountry ? (flag.map { $0 + " " } ?? "") + title : title }
    }

    private struct Index: Codable { var playlists: [Entry] }

    /// Genres with a name of their own in Russian and Ukrainian; the rest keep the English one.
    static var genres: [String: String] { [
        "chill": tr("Спокойная"),
        "christian": tr("Христианская"),
        "christmas": tr("Рождество"),
        "classical": tr("Классика"),
        "easy-listening": tr("Лёгкая музыка"),
        "folk": tr("Фолк"),
        "instrumental": tr("Инструментальная"),
        "kids": tr("Детское"),
        "news": tr("Новости"),
        "oldies": tr("Старые хиты"),
        "religious": tr("Религиозное"),
        "sports": tr("Спорт"),
        "talk": tr("Разговорное"),
        "top-40": tr("Хиты"),
        "world": tr("Музыка мира"),
    ] }

    private static var cache: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("radio-catalog.json")
    }

    static func decode(_ data: Data) -> [Entry]? {
        guard let i = try? JSONDecoder().decode(Index.self, from: data) else { return nil }
        let list = i.playlists.filter { ($0.type == "country" || $0.type == "genre") && $0.stations > 0 && URL(string: $0.url) != nil }
        return list.isEmpty ? nil : list
    }

    /// The list of lists: kept for a day, the old one is used when there is no internet.
    static func load(fresh: Bool = false) async -> [Entry]? {
        let old = (try? Data(contentsOf: cache)).flatMap(decode)
        let age = (try? cache.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate).map { -$0.timeIntervalSinceNow } ?? .infinity
        if let old, !fresh, age < 86400 { return old }
        guard let (data, r) = try? await URLSession.shared.data(for: URLRequest(url: index, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)),
              (r as? HTTPURLResponse)?.statusCode == 200, let list = decode(data) else { return old }
        try? data.write(to: cache, options: .atomic)
        return list
    }

    /// The stations of one list, all put in the entry's group.
    static func stations(_ e: Entry) async -> [Station]? {
        guard let url = URL(string: e.url),
              let (data, r) = try? await URLSession.shared.data(for: URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)),
              (r as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return stations(StationList.text(data), group: e.group)
    }

    static func stations(_ text: String, group: String) -> [Station] {
        StationList.parse(text).stations.map {
            var s = $0
            s.group = group
            return s
        }
    }
}

extension Stations {
    private static let catalogKey = "radioCatalogGroups"

    /// Groups that came from the catalog: the group's name → the id of its list.
    var catalogGroups: [String: String] {
        get { UserDefaults.standard.dictionary(forKey: Self.catalogKey) as? [String: String] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: Self.catalogKey) }
    }

    /// The group of this list, while any of its stations are still in the player: stations removed by hand do not leave it "added".
    func group(of e: RadioCatalog.Entry) -> String? {
        guard let g = catalogGroups.first(where: { $0.value == e.type + ":" + e.id })?.key else { return nil }
        return all.contains { $0.group == g } ? g : nil
    }

    /// Adds a list from the catalog, or brings an added one up to date:
    /// new stations come in, the ones gone from the list leave, favourites and what is known about the others stay.
    func take(_ list: [Station], from e: RadioCatalog.Entry) -> (added: Int, removed: Int) {
        let group = self.group(of: e) ?? e.group
        let urls = Set(list.map(\.url))
        let gone = Set(all.filter { $0.group == group && $0.favourite != true && !urls.contains($0.url) }.map(\.id))
        if !gone.isEmpty { remove(gone) }
        let fresh = list.map {
            var s = $0
            s.group = group
            return s
        }
        let added = add(fresh)
        catalogGroups[group] = e.type + ":" + e.id
        return (added, gone.count)
    }

    /// Takes the whole group away, favourites too.
    func drop(_ e: RadioCatalog.Entry) {
        guard let group = group(of: e) else { return }
        remove(Set(all.filter { $0.group == group }.map(\.id)))
        catalogGroups[group] = nil
    }
}
