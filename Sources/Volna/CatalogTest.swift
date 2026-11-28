#if DEBUG
import Foundation

extension Demo {
    /// A piece of index.json of github.com/AlonDrilich/radio-playlists, so that tests and screenshots need no internet.
    static let catalogSample = """
    {"generated": "2026-11-23", "playlists": [
    {"type": "country", "id": "ua", "name": "Ukraine", "flag": "🇺🇦", "stations": 279, "url": "https://example.com/countries/ua.m3u"},
    {"type": "country", "id": "pl", "name": "Poland", "flag": "🇵🇱", "stations": 300, "url": "https://example.com/countries/pl.m3u"},
    {"type": "country", "id": "de", "name": "Germany", "flag": "🇩🇪", "stations": 300, "url": "https://example.com/countries/de.m3u"},
    {"type": "country", "id": "us", "name": "United States", "flag": "🇺🇸", "stations": 300, "url": "https://example.com/countries/us.m3u"},
    {"type": "country", "id": "gb", "name": "United Kingdom", "flag": "🇬🇧", "stations": 300, "url": "https://example.com/countries/gb.m3u"},
    {"type": "country", "id": "fr", "name": "France", "flag": "🇫🇷", "stations": 300, "url": "https://example.com/countries/fr.m3u"},
    {"type": "country", "id": "it", "name": "Italy", "flag": "🇮🇹", "stations": 300, "url": "https://example.com/countries/it.m3u"},
    {"type": "country", "id": "ge", "name": "Georgia", "flag": "🇬🇪", "stations": 64, "url": "https://example.com/countries/ge.m3u"},
    {"type": "country", "id": "md", "name": "Moldova", "flag": "🇲🇩", "stations": 51, "url": "https://example.com/countries/md.m3u"},
    {"type": "genre", "id": "jazz", "name": "Jazz", "stations": 300, "url": "https://example.com/genres/jazz.m3u"},
    {"type": "genre", "id": "news", "name": "News", "stations": 300, "url": "https://example.com/genres/news.m3u"},
    {"type": "genre", "id": "rock", "name": "Rock", "stations": 300, "url": "https://example.com/genres/rock.m3u"},
    {"type": "top", "id": "top", "name": "Top", "stations": 500, "url": "https://example.com/top/top.m3u"}
    ]}
    """

    static let catalogM3U = """
    #EXTM3U
    # Radio stations in Ukraine
    # 72FM: https://72fm.com/station/1?source=m3u
    #EXTINF:-1 group-title="Ukraine" radio="true",Kiss FM 106.5
    http://online.kissfm.ua/KissFM
    #EXTINF:-1 tvg-logo="https://lux.fm/favicons/apple-touch-icon.png" group-title="Ukraine" radio="true",Люкс FМ 103.1
    http://lux.radio.tvstitch.com/kyiv/lux_adv_sd
    #EXTINF:-1 group-title="Ukraine" radio="true",Радіо Релакс
    https://online.radiorelax.ua/RadioRelax
    """

    /// The catalog's list of lists, a list taken into a group, brought up to date and taken away.
    static func catalogTest(_ stations: Stations, _ check: (String, Bool, String) -> Void) {
        let saved = stations.all, savedGroups = stations.catalogGroups
        let list = RadioCatalog.decode(Data(catalogSample.utf8)) ?? []
        check("catalog: countries and genres, no tops", list.count == 12 && list.filter(\.isCountry).count == 9, "\(list.count)")
        guard let ua = list.first(where: { $0.id == "ua" }) else { return check("catalog: Ukraine", false, "") }
        check("catalog: group with the flag", ua.group.hasPrefix("🇺🇦 "), ua.group)

        let found = RadioCatalog.stations(catalogM3U, group: ua.group)
        check("catalog: stations read, logo kept", found.count == 3 && found[1].logo != nil && found.allSatisfy { $0.group == ua.group }, "\(found.count)")
        stations.replace([])
        stations.catalogGroups = [:]
        let first = stations.take(found, from: ua)
        check("catalog: added", first.added == 3 && stations.group(of: ua) == ua.group, "\(first)")
        // a week later: one station left the list, one came; the favourite that left stays
        stations.toggleFavourite(stations.all[0].id)
        var next = Array(found.dropFirst(1))
        next.append(Station(name: "Нова", url: "https://example.com/new", group: ua.group))
        let fav = Array(found.dropFirst(2)) + [next.last!]
        let r = stations.take(fav, from: ua)
        check("catalog: update keeps the favourite", r.added == 1 && r.removed == 1 && stations.all.count == 3 && stations.all.contains { $0.favourite == true }, "\(r) \(stations.all.count)")
        let kept = stations.all
        stations.remove(Set(kept.map(\.id)))
        check("catalog: not added once its stations are removed by hand", stations.group(of: ua) == nil, "")
        stations.replace(kept)
        stations.drop(ua)
        check("catalog: group taken away", stations.all.isEmpty && stations.group(of: ua) == nil, "\(stations.all.count)")

        stations.replace(saved)
        stations.catalogGroups = savedGroups
    }
}
#endif
