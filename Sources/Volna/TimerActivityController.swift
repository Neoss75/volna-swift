import ActivityKit
import Combine
import Foundation

/// Starts, updates and ends the Live Activity: while the sleep timer runs or the radio is recorded.
@MainActor
final class TimerActivityController {
    private var activity: Activity<VolnaActivity>?
    private var shown: VolnaActivity.ContentState?
    private var watching: AnyCancellable?

    init() {
        // one left over from before the app was closed
        for a in Activity<VolnaActivity>.activities { Task { await a.end(nil, dismissalPolicy: .immediate) } }
    }

    /// Follows the timer and the recording; `title` and `accent` are read whenever they change.
    func watch(_ player: Player, title: @escaping @MainActor () -> String, accent: @escaping @MainActor () -> String) {
        watching = Publishers.CombineLatest3(player.$sleepAt, player.$sleepAfterTrack, player.live.recorder.$since)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] at, after, since in
                MainActor.assumeIsolated {
                    self?.show(VolnaActivity.ContentState(sleepAt: at, afterSong: after, recordingSince: since, title: title()), accent: accent())
                }
            }
    }

    /// The song or the station changed.
    func retitle(_ title: String) {
        guard var s = shown, s.title != title else { return }
        s.title = title
        show(s, accent: nil)
    }

    private func show(_ s: VolnaActivity.ContentState, accent: String?) {
        guard s != shown else { return }
        shown = s
        guard !s.isEmpty else {
            if let a = activity {
                activity = nil
                Task { await a.end(nil, dismissalPolicy: .immediate) }
            }
            return
        }
        // the timer's end makes it out of date: the system greys it if the app could not end it
        let content = ActivityContent(state: s, staleDate: s.sleepAt?.addingTimeInterval(30))
        if let a = activity, a.activityState == .active {
            Task { await a.update(content) }
        } else if let accent, ActivityAuthorizationInfo().areActivitiesEnabled {
            activity = try? Activity.request(attributes: VolnaActivity(accent: accent, lang: Lang.current.rawValue), content: content)
        }
    }
}
