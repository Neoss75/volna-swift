#if DEBUG
import Foundation

extension Demo {
    /// Music that starts by itself may start quietly.
    static func softStartTest(_ library: Library, _ player: Player, _ settings: Settings, _ check: (String, Bool, String) -> Void, _ wait: (Double) async -> Void) async {
        let ids = library.tracks.map(\.id)
        guard let first = ids.first else { return check("quiet start: songs", false, "") }
        let saved = settings.v
        player.play(first, from: ids)
        await wait(1)

        settings.v.softStart = false
        player.pause()
        player.resumeSoftly()
        await wait(0.3)
        check("quiet start: off by choice", player.isPlaying && player.graph.master == 1, String(format: "%.2f", player.graph.master))

        settings.v.softStart = true
        player.pause()
        player.resumeSoftly()
        await wait(1)
        let quiet = player.graph.master
        check("quiet start", player.isPlaying && quiet > 0 && quiet < 0.3, String(format: "%.2f", quiet))
        // paused: it does not grow in silence
        player.pause()
        await wait(0.3)
        let held = player.graph.master
        await wait(1.5)
        check("quiet start waits for the sound", player.graph.master == held && held < 0.5, String(format: "%.2f %.2f", held, player.graph.master))
        player.resume()
        await wait(Player.softSeconds + 2)
        check("quiet start grows to the full volume", player.isPlaying && player.graph.master == 1, String(format: "%.2f", player.graph.master))
        player.pause()
        player.resume()
        await wait(0.3)
        check("a touch starts at the full volume", player.isPlaying && player.graph.master == 1, String(format: "%.2f", player.graph.master))

        player.pause()
        settings.v = saved
    }
}
#endif
