import CarPlay
import Combine
import UIKit

/// The scene CarPlay opens in the car. The lists are Apple's own templates; the playing song is shown on Apple's
/// Now Playing screen, which reads what `NowPlaying` already tells the lock screen.
final class CarPlayScene: UIResponder, CPTemplateApplicationSceneDelegate {
    private var menu: CarPlayMenu?

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene, didConnect interfaceController: CPInterfaceController) {
        MainActor.assumeIsolated {
            let m = CarPlayMenu(car: interfaceController)
            menu = m
            m.start()
        }
    }

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene, didDisconnectInterfaceController interfaceController: CPInterfaceController) {
        MainActor.assumeIsolated {
            menu?.stop()
            menu = nil
        }
    }
}

/// Songs, playlists and radio as lists on the car's screen.
@MainActor
final class CarPlayMenu {
    private weak var car: CPInterfaceController?
    private var watch: Set<AnyCancellable> = []
    private var later: Task<Void, Never>?
    private(set) var songsTab: CPListTemplate?
    private(set) var playlistsTab: CPListTemplate?
    private(set) var radioTab: CPListTemplate?

    init(car: CPInterfaceController?) {
        self.car = car
    }

    private var library: Library? { SiriBridge.library }
    private var player: Player? { SiriBridge.player }
    private var stations: Stations? { SiriBridge.stations }
    /// A car screen shows only so many rows in one list.
    static var cap: Int { max(12, CPListTemplate.maximumItemCount) }

    func start() {
        let songs = CPListTemplate(title: tr("Песни"), sections: [])
        songs.tabImage = UIImage(systemName: "music.note")
        let lists = CPListTemplate(title: tr("Плейлисты"), sections: [])
        lists.tabImage = UIImage(systemName: "music.note.list")
        let radio = CPListTemplate(title: tr("Радио"), sections: [])
        radio.tabImage = UIImage(systemName: "dot.radiowaves.left.and.right")
        songsTab = songs
        playlistsTab = lists
        radioTab = radio
        refresh()
        // the car came back while the sound keeps going (a song or the radio): open the playing screen, not the lists
        let playing = player?.isPlaying == true
        car?.setRootTemplate(CPTabBarTemplate(templates: [songs, lists, radio]), animated: false) { [weak self] _, _ in
            if playing { Task { @MainActor in self?.showPlaying() } }
        }
        // the lists follow what is added or removed on the phone
        let soon: () -> Void = { [weak self] in Task { @MainActor in self?.refreshSoon() } }
        library?.$tracks.dropFirst().sink { _ in soon() }.store(in: &watch)
        library?.$playlists.dropFirst().sink { _ in soon() }.store(in: &watch)
        library?.$favourites.dropFirst().sink { _ in soon() }.store(in: &watch)
        stations?.$all.dropFirst().sink { _ in soon() }.store(in: &watch)
    }

    func stop() {
        watch.removeAll()
        later?.cancel()
    }

    private func refreshSoon() {
        later?.cancel()
        later = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            self?.refresh()
        }
    }

    /// The three tabs anew.
    func refresh() {
        songsTab?.updateSections(songSections())
        playlistsTab?.updateSections(playlistSections())
        radioTab?.updateSections(radioSections())
        songsTab?.emptyViewTitleVariants = [tr("Песен пока нет")]
        songsTab?.emptyViewSubtitleVariants = [tr("Добавьте музыку в Волну на iPhone.")]
        playlistsTab?.emptyViewTitleVariants = [tr("Плейлистов пока нет")]
        radioTab?.emptyViewTitleVariants = [tr("Станций пока нет")]
        radioTab?.emptyViewSubtitleVariants = [tr("Добавьте станции в Волну на iPhone.")]
    }

    // MARK: Songs

    func songSections() -> [CPListSection] {
        guard let library, !library.tracks.isEmpty else { return [] }
        let all = library.tracks
        let shuffle = CPListItem(text: tr("Перемешать"), detailText: plural(all.count, tr("песня"), tr("песни"), tr("песен")),
                                 image: UIImage(systemName: "shuffle"))
        shuffle.handler = { [weak self] _, done in
            self?.player?.playShuffled(all.map(\.id))
            self?.showPlaying()
            done()
        }
        let groups: [(String, String, () -> CPListTemplate)] = [
            (tr("Избранное"), "heart", { [unowned self] in self.songList(tr("Избранное"), .favourites) }),
            (tr("Альбомы"), "square.stack", { [unowned self] in self.groupList(tr("Альбомы"), albums: true) }),
            (tr("Исполнители"), "music.mic", { [unowned self] in self.groupList(tr("Исполнители"), albums: false) }),
        ]
        let open = groups.map { g -> CPListItem in
            let item = CPListItem(text: g.0, detailText: nil, image: UIImage(systemName: g.1))
            item.accessoryType = .disclosureIndicator
            item.handler = { [weak self] _, done in
                self?.car?.pushTemplate(g.2(), animated: true, completion: nil)
                done()
            }
            return item
        }
        return [CPListSection(items: [shuffle] + open),
                CPListSection(items: songItems(all), header: tr("Песни"), sectionIndexTitle: nil)]
    }

    /// Rows of songs; a tap plays the song with the whole list after it.
    func songItems(_ list: [Track]) -> [CPListItem] {
        let ids = list.map(\.id)
        let playing = player?.current?.id
        let items = list.prefix(Self.cap).map { t -> CPListItem in
            let item = CPListItem(text: t.title, detailText: t.artist.isEmpty ? nil : t.artist,
                                  image: ArtworkStore.cachedThumbnail(for: t.id) ?? UIImage(systemName: "music.note"))
            item.isPlaying = t.id == playing
            item.handler = { [weak self] _, done in
                self?.player?.play(t.id, from: ids)
                self?.showPlaying()
                done()
            }
            return item
        }
        // covers come a moment later, made away from the screen's thread
        let pairs = zip(list.prefix(Self.cap), items).filter { $0.0.hasArtwork && ArtworkStore.cachedThumbnail(for: $0.0.id) == nil }
        if !pairs.isEmpty {
            Task {
                for (t, item) in pairs {
                    if let image = await ArtworkStore.thumbnail(for: t.id) { item.setImage(image) }
                }
            }
        }
        return Array(items)
    }

    func songList(_ title: String, _ c: SongCollection) -> CPListTemplate {
        let songs = library.map { lib in SiriBridge.stats.map { lib.songs(in: c, stats: $0) } ?? [] } ?? []
        let t = CPListTemplate(title: title, sections: [CPListSection(items: songItems(songs))])
        t.emptyViewTitleVariants = [tr("Здесь пока пусто")]
        return t
    }

    /// Albums or artists, each opening its songs.
    func groupList(_ title: String, albums: Bool) -> CPListTemplate {
        var order: [String] = [], byKey: [String: [Track]] = [:]
        for t in library?.tracks ?? [] {
            let key = albums ? Library.albumKey(t) : Library.artistKey(t)
            if byKey[key] == nil { order.append(key) }
            byKey[key, default: []].append(t)
        }
        let groups = order.compactMap { key -> (key: String, title: String, detail: String, first: Track)? in
            guard let list = byKey[key], let first = list.first else { return nil }
            let n = plural(list.count, tr("песня"), tr("песни"), tr("песен"))
            if albums {
                let who = Set(list.map { Library.artistKey($0) }).count > 1 ? tr("Разные исполнители") : first.artist
                return (key, key.isEmpty ? tr("Без альбома") : first.album, who.isEmpty ? n : who + " · " + n, first)
            }
            return (key, key.isEmpty ? tr("Неизвестный исполнитель") : first.artist, n, first)
        }
        .sorted { a, b in
            // "no album" and "unknown artist" go last
            a.key.isEmpty != b.key.isEmpty ? b.key.isEmpty : a.title.localizedStandardCompare(b.title) == .orderedAscending
        }
        let items = groups.prefix(Self.cap).map { g -> CPListItem in
            let item = CPListItem(text: g.title, detailText: g.detail,
                                  image: ArtworkStore.cachedThumbnail(for: g.first.id) ?? UIImage(systemName: albums ? "square.stack" : "music.mic"))
            item.accessoryType = .disclosureIndicator
            item.handler = { [weak self] _, done in
                guard let self else { return done() }
                self.car?.pushTemplate(self.songList(g.title, albums ? .album(g.key) : .artist(g.key)), animated: true, completion: nil)
                done()
            }
            return item
        }
        return CPListTemplate(title: title, sections: [CPListSection(items: Array(items))])
    }

    // MARK: Playlists

    func playlistSections() -> [CPListSection] {
        guard let library else { return [] }
        var rows: [(String, String, SongCollection)] = []
        if !library.favourites.isEmpty { rows.append((tr("Избранное"), "heart", .favourites)) }
        rows += library.playlists.map { ($0.name, "music.note.list", .playlist($0.id)) }
        guard !rows.isEmpty else { return [] }
        let items = rows.prefix(Self.cap).map { r -> CPListItem in
            let item = CPListItem(text: r.0, detailText: nil, image: UIImage(systemName: r.1))
            item.accessoryType = .disclosureIndicator
            item.handler = { [weak self] _, done in
                guard let self else { return done() }
                self.car?.pushTemplate(self.songList(r.0, r.2), animated: true, completion: nil)
                done()
            }
            return item
        }
        return [CPListSection(items: Array(items))]
    }

    // MARK: Radio

    func radioSections() -> [CPListSection] {
        guard let stations, !stations.all.isEmpty else { return [] }
        let ids = stations.ordered.map(\.id)
        let playing = player?.radio?.id
        var left = Self.cap
        var waiting: [(Station, CPListItem)] = []
        let sections = stations.sections.compactMap { s -> CPListSection? in
            guard left > 0 else { return nil }
            let items = s.stations.prefix(left).map { st -> CPListItem in
                let logo = Logos.shared.image(st, big: false)
                let item = CPListItem(text: st.name, detailText: st.group, image: logo ?? UIImage(systemName: "dot.radiowaves.left.and.right"))
                item.isPlaying = st.id == playing
                item.handler = { [weak self] _, done in
                    self?.player?.play(st, from: ids)
                    self?.showPlaying()
                    done()
                }
                if logo == nil, st.logo != nil { waiting.append((st, item)) }
                return item
            }
            left -= items.count
            return items.isEmpty ? nil : CPListSection(items: Array(items), header: s.title, sectionIndexTitle: nil)
        }
        // logos that are still downloading are put in when they come
        if !waiting.isEmpty {
            Task { [waiting] in
                var waiting = waiting
                for _ in 0..<5 where !waiting.isEmpty {
                    try? await Task.sleep(for: .seconds(2))
                    waiting.removeAll { st, item in
                        guard let image = Logos.shared.image(st, big: false) else { return false }
                        item.setImage(image)
                        return true
                    }
                }
            }
        }
        return sections
    }

    // MARK: Playing

    /// Apple's screen of the playing song, once.
    func showPlaying() {
        guard let car else { return }
        let now = CPNowPlayingTemplate.shared
        if car.topTemplate === now { return }
        if car.templates.contains(where: { $0 === now }) {
            car.pop(to: now, animated: true, completion: nil)
        } else {
            car.pushTemplate(now, animated: true, completion: nil)
        }
    }
}
