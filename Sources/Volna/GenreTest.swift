#if DEBUG
import Foundation

extension Demo {
    /// Genres to equaliser settings, and the icons named in a station's page.
    static func genreTest(_ settings: Settings, _ check: (String, Bool, String) -> Void) {
        let cases: [(String?, String?)] = [
            ("Rock", "rock"), ("Classic Rock", "rock"), ("(17)", "rock"), ("17", "rock"), ("Hip-Hop", "bass"), ("Русский рэп", "bass"),
            ("Deep House", "electro"), ("Jazz", "jazz"), ("Classical", "classic"), ("Шансон", "vocal"), ("Pop", "pop"),
            ("Поп", "pop"), ("K-Pop", "pop"), ("Pop Punk", "rock"), ("Audiobook", nil), (nil, nil), ("", nil),
        ]
        let wrong = cases.filter { GenreEQ.preset(for: $0.0)?.id != $0.1 }.map { "\($0.0 ?? "nil")→\(GenreEQ.preset(for: $0.0)?.id ?? "nil")" }
        check("genre → equaliser", wrong.isEmpty, wrong.joined(separator: ", "))
        check("genre: old ID3 numbers", GenreEQ.name("(32)") == "Classical" && GenreEQ.name("(9)Heavy") == "Heavy", "")

        // on: the genre chooses; off: your own setting comes back
        let saved = settings.v
        let own: [Double] = [1, 2, 3, 0, 0, 0, 0, 0, 0, 1]
        settings.v.eqGenre = false
        settings.v.bands = own
        var rock = Track(id: UUID(), bookmark: Data(), path: "/a.mp3", title: "a", artist: "", album: "", duration: 1, hasArtwork: false)
        rock.genre = "Rock"
        settings.setGenreEQ(true, current: rock)
        let rockBands = EQPreset.all.first { $0.id == "rock" }?.bands ?? []
        check("genre eq: on takes the genre", settings.v.bands == rockBands && settings.v.ownBands == own, "")
        settings.setGenreEQ(false, current: rock)
        check("genre eq: off gives your own back", settings.v.bands == own && settings.v.ownBands == nil && !settings.v.eqGenre, "")
        settings.v = saved

        // the icons of a page: apple-touch first, bigger first, no SVG
        let page = """
        <html><head><link rel="icon" href="/favicon.ico" type="image/x-icon"/>
        <link rel='icon' sizes='192x192' href='https://cdn.example.com/i192.png'>
        <link rel="icon" href="/logo.svg">
        <link rel="apple-touch-icon" href="/static/img/app.webp" /></head></html>
        """
        let found = LogoFinder.icons(in: page, base: URL(string: "https://www.kissfm.ua/")!).map(\.absoluteString)
        check("logo: icons of a page", found == ["https://www.kissfm.ua/static/img/app.webp", "https://cdn.example.com/i192.png", "https://www.kissfm.ua/favicon.ico"],
              found.joined(separator: " "))
        check("logo: site without https", LogoFinder.web("kissfm.ua")?.absoluteString == "https://kissfm.ua" && LogoFinder.web("not a site") == nil, "")
    }
}
#endif
