#if DEBUG
import AVFoundation
import Foundation
import UIKit

extension Demo {
    /// Music goes on when headphones are connected; it may start quietly.
    static func connectTest(_ library: Library, _ player: Player, _ settings: Settings, _ headphones: Headphones, _ check: (String, Bool, String) -> Void, _ wait: (Double) async -> Void) async {
        let ids = library.tracks.map(\.id)
        guard let first = ids.first else { return check("connect: songs", false, "") }
        let saved = settings.v
        /// Paused, then iOS says that this output has appeared.
        func plug(_ port: AVAudioSession.Port) async {
            player.pause()
            await wait(0.3)
            Headphones.fake = (port, "Connect Test", "connect test")
            NotificationCenter.default.post(name: AVAudioSession.routeChangeNotification, object: AVAudioSession.sharedInstance(),
                                            userInfo: [AVAudioSessionRouteChangeReasonKey: AVAudioSession.RouteChangeReason.newDeviceAvailable.rawValue])
            await wait(2)
        }
        player.play(first, from: ids)
        await wait(1)

        settings.v.playOnConnect = false
        settings.v.softStart = false
        await plug(.bluetoothA2DP)
        check("connect: off by choice", !player.isPlaying, "")
        settings.v.playOnConnect = true
        for port in [AVAudioSession.Port.bluetoothA2DP, .headphones, .usbAudio] {
            await plug(port)
            check("connect: plays in \(port.rawValue)", player.isPlaying && player.current?.id == first && player.graph.master == 1, String(format: "%.2f", player.graph.master))
        }
        for port in [AVAudioSession.Port.carAudio, .builtInSpeaker, .bluetoothHFP, .airPlay] {
            await plug(port)
            check("connect: silent in \(port.rawValue)", !player.isPlaying, "")
        }
        player.leftAt = Date().addingTimeInterval(-3600)
        await plug(.bluetoothA2DP)
        // the pause in plug() found nothing to stop, so the time stays old
        check("connect: old news do not start music", !player.isPlaying, "")
        // left a moment ago: awake while paused, not while playing and not without the switch
        player.resume()
        await wait(0.3)
        player.leftAt = Date()
        player.pause()
        let awake = player.awake != .invalid
        player.resume()
        let playing = player.awake != .invalid
        settings.v.playOnConnect = false
        player.pause()
        check("connect: awake after the pause", awake && !playing && player.awake == .invalid, "\(awake) \(playing) \(player.awake != .invalid)")
        settings.v.playOnConnect = true
        player.leftAt = nil

        settings.v.softStart = true
        await plug(.bluetoothA2DP)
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
        Headphones.fake = nil
        headphones.look()
        for d in headphones.data.devices where d.name == "Connect Test" { headphones.forget(d.id) }
    }
}
#endif
