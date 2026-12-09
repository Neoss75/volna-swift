import ActivityKit
import Foundation

/// The Live Activity of the player: the sleep timer counting down and the radio being recorded,
/// on the lock screen and in the Dynamic Island. What plays is already in the system's own player.
struct VolnaActivity: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// When the music stops.
        var sleepAt: Date?
        /// The music stops at the end of this song.
        var afterSong = false
        /// The radio is being recorded since then.
        var recordingSince: Date?
        /// The song or the station.
        var title = ""

        var isEmpty: Bool { sleepAt == nil && !afterSong && recordingSince == nil }
    }

    /// The colour of the app, see `WidgetState.accent`.
    var accent: String
    var lang: String
}
