#if DEBUG
import CarPlay
import Foundation

extension Demo {
    /// The car's lists, built without a car: what they hold and what a tap does.
    static func carPlayTest(_ library: Library, _ player: Player, _ stations: Stations, _ check: (String, Bool, String) -> Void, _ wait: (Double) async -> Void) async {
        let menu = CarPlayMenu(car: nil)
        menu.start()
        defer { menu.stop() }
        let songs = menu.songsTab?.sections ?? []
        let rows = songs.last?.items.count ?? 0
        check("carplay: songs tab", songs.count == 2 && songs.first?.items.count == 4 && rows == min(library.tracks.count, CarPlayMenu.cap),
              "\(songs.count) \(rows) of \(library.tracks.count)")
        let albums = menu.groupList("", albums: true).sections.first?.items.count ?? 0
        let wantAlbums = Set(library.tracks.map { Library.albumKey($0) }).count
        check("carplay: albums", albums == min(wantAlbums, CarPlayMenu.cap) && albums > 0, "\(albums) of \(wantAlbums)")
        let artists = menu.groupList("", albums: false).sections.first?.items.count ?? 0
        check("carplay: artists", artists == min(Set(library.tracks.map { Library.artistKey($0) }).count, CarPlayMenu.cap), "\(artists)")
        let lists = menu.playlistsTab?.sections.first?.items.count ?? 0
        let wantLists = library.playlists.count + (library.favourites.isEmpty ? 0 : 1)
        check("carplay: playlists", lists == min(wantLists, CarPlayMenu.cap), "\(lists) of \(wantLists)")
        let radio = (menu.radioTab?.sections ?? []).reduce(0) { $0 + $1.items.count }
        check("carplay: radio", radio == min(stations.all.count, CarPlayMenu.cap), "\(radio) of \(stations.all.count)")

        // a tap on the second song plays it
        if library.tracks.count >= 2, let item = songs.last?.items[1] as? CPListItem {
            var done = false
            item.handler?(item) { done = true }
            await wait(1)
            check("carplay: tap plays the song", done && player.current?.id == library.tracks[1].id && player.isPlaying,
                  player.current?.title ?? "-")
        }
        // a tap on a station plays it
        if let item = menu.radioTab?.sections.first?.items.first as? CPListItem, let first = stations.ordered.first {
            item.handler?(item) {}
            await wait(1)
            check("carplay: tap plays the station", player.radio?.id == first.id, player.radio?.name ?? "-")
            player.pause()
        }
        // the lists follow the library
        let before = menu.playlistsTab?.sections.first?.items.count ?? 0
        let id = library.createPlaylist("CarPlay test", with: library.tracks.prefix(1).map(\.id)).id
        await wait(1.5)
        let after = menu.playlistsTab?.sections.first?.items.count ?? 0
        check("carplay: new playlist shows", after == min(before + 1, CarPlayMenu.cap), "\(before) → \(after)")
        library.deletePlaylist(id)
    }
}
#endif
