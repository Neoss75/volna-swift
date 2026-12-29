import SwiftUI

enum Panel: String, Identifiable {
    case list, queue, radio, eq, fx, stats
    var id: String { rawValue }
}

enum ImportKind { case files, folder, stations, profile }

enum Prompt: Equatable {
    case newPlaylist(UUID?)
    case rename(UUID, String)
}

/// What is open on the screen right now.
@MainActor
final class UIState: ObservableObject {
    @Published var panel: Panel? { didSet { if panel != .fx { settingsPath = [] } } }
    @Published var settingsPath: [SettingsPage] = []
    @Published var importing: ImportKind?
    /// The videos of Photos, to take the sound from.
    @Published var pickingVideo = false
    @Published var prompt: Prompt?
    @Published var coverFor: UUID?
    @Published var editing: UUID?
    /// The sheet for a new station, or for changing one.
    @Published var stationSheet: StationSheet?
    /// The catalog of stations by country and genre.
    @Published var catalog = false
    /// The songs recognised on the radio, see `HeardView`.
    @Published var heard = false
    /// The card of a song to share, see `ShareCardSheet`.
    @Published var sharing: ShareRequest?
    @Published var listTab = ListTab.songs
    @Published var collection = SongCollection.all
    /// The full-screen visualisation is shown.
    @Published var saver = false
    private(set) var lastTouch = Date()
    private(set) var touching = false

    var nothingOpen: Bool { panel == nil && importing == nil && !pickingVideo && prompt == nil && coverFor == nil && editing == nil && stationSheet == nil && !catalog }

    func touch(_ down: Bool) {
        touching = down
        lastTouch = Date()
    }

    func add(_ kind: ImportKind) {
        importing = kind
    }
}

@main
struct VolnaApp: App {
    /// «Play at launch» is done once, at the first coming to the front.
    private static var launched = false
    @StateObject private var library: Library
    @StateObject private var settings: Settings
    @StateObject private var stats: Stats
    @StateObject private var covers: CoverFinder
    @StateObject private var stations: Stations
    @StateObject private var headphones: Headphones
    @StateObject private var player: Player
    @StateObject private var ui = UIState()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let library = Library(), settings = Settings(), stats = Stats()
        let covers = CoverFinder(library: library, settings: settings), stations = Stations()
        _stations = StateObject(wrappedValue: stations)
        let headphones = Headphones()
        _headphones = StateObject(wrappedValue: headphones)
        _library = StateObject(wrappedValue: library)
        _settings = StateObject(wrappedValue: settings)
        _stats = StateObject(wrappedValue: stats)
        _covers = StateObject(wrappedValue: covers)
        // made right now, not with the first screen: Siri and the widget may start the app without any screen
        let player = Player(library: library, settings: settings, stats: stats, covers: covers, stations: stations, headphones: headphones)
        _player = StateObject(wrappedValue: player)
        SiriBridge.library = library
        SiriBridge.player = player
        SiriBridge.stations = stations
        SiriBridge.settings = settings
        SiriBridge.stats = stats
        library.onAdopt = { [weak stats] in stats?.rename($0) }
        stations.listened = { [weak stats] in (stats?.data.radio ?? [:]).mapValues(\.seconds) }
    }

    var body: some Scene {
        WindowGroup {
            PlayerScreen()
                .environmentObject(library)
                .environmentObject(settings)
                .environmentObject(stats)
                .environmentObject(covers)
                .environmentObject(player)
                .environmentObject(player.clock)
                .environmentObject(player.analyzer)
                .environmentObject(player.live)
                .environmentObject(player.scrobbler)
                .environmentObject(player.extras)
                .environmentObject(stations)
                .environmentObject(headphones)
                .environmentObject(ui)
                .environmentObject(Toaster.shared)
                .preferredColorScheme(settings.colorScheme)
                .tint(settings.accent)
                .onOpenURL { SharedFiles.open($0, library) }
            #if DEBUG
                .task { await Demo.run(library: library, player: player, settings: settings, ui: ui, stations: stations, headphones: headphones) }
            #endif
        }
        .onChange(of: library.tracks.count) { _, _ in ShortcutRefresh.soon() }
        .onChange(of: stations.all.count) { _, _ in ShortcutRefresh.soon() }
        .onChange(of: library.playlists.count) { _, _ in ShortcutRefresh.soon() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { VolnaShortcuts.updateAppShortcutParameters() }
            if phase == .active { player.graph.show(true) } else if phase == .background { player.graph.show(false) }
            if phase == .active { RateAsk.maybeAsk(stats) } else { RateAsk.cancel() }
            if phase == .active, !Self.launched {
                Self.launched = true
                if settings.v.playAtLaunch, !ProcessInfo.processInfo.arguments.contains("-demo") { player.playAtLaunch() }
            }
            if phase == .active {
                // files deleted in «Files» while the player was away go from the list
                if settings.v.refreshFolders { Task { await library.refreshFolders(quiet: true) } }
                else { Task { await library.refreshOwn() } }
            }
            if phase == .background, !player.isPlaying, stations.check?.running == true { stations.endCheck() }
            if phase != .active {
                player.save()
                headphones.write()
                library.saveNow(wait: true)
                stations.saveNow()
                stats.saveNow()
            }
        }
    }
}

/// Siri learns the names of songs, playlists and stations once after a change, not after every one of
/// the hundreds of songs a folder brings.
@MainActor
enum ShortcutRefresh {
    private static var waiting: Task<Void, Never>?

    static func soon() {
        waiting?.cancel()
        waiting = Task {
            try? await Task.sleep(for: .seconds(3))
            if !Task.isCancelled { VolnaShortcuts.updateAppShortcutParameters() }
        }
    }
}
