import ActivityKit
import SwiftUI
import WidgetKit

/// The sleep timer and the radio recording on the lock screen and in the Dynamic Island.
struct TimerActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: VolnaActivity.self) { context in
            TimerActivityView(state: context.state, accent: Self.accent(context.attributes))
                .padding(16)
                .activityBackgroundTint(.black.opacity(0.55))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let s = context.state, accent = Self.accent(context.attributes)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { TimerIcon(state: s, accent: accent).font(.system(size: 22)).padding(.leading, 6) }
                DynamicIslandExpandedRegion(.trailing) { TimerCount(state: s).font(.system(size: 22, weight: .semibold).monospacedDigit()).padding(.trailing, 6) }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 2) {
                        Text(TimerText.label(s)).font(.system(size: 13, weight: .semibold)).foregroundStyle(accent)
                        if !s.title.isEmpty { Text(s.title).font(.system(size: 13)).foregroundStyle(.secondary).lineLimit(1) }
                    }
                }
            } compactLeading: {
                TimerIcon(state: s, accent: accent)
            } compactTrailing: {
                TimerCount(state: s).font(.system(size: 14, weight: .semibold).monospacedDigit()).frame(maxWidth: 56)
            } minimal: {
                TimerIcon(state: s, accent: accent)
            }
            .keylineTint(accent)
        }
    }

    private static func accent(_ a: VolnaActivity) -> Color {
        Lang.apply(a.lang)
        var w = WidgetState()
        w.accent = a.accent
        return w.accentColor
    }
}

enum TimerText {
    static func label(_ s: VolnaActivity.ContentState) -> String {
        if s.sleepAt != nil || s.afterSong {
            let sleep = s.afterSong ? tr("Таймер сна: до конца песни") : tr("Таймер сна")
            return s.recordingSince != nil ? sleep + " · " + tr("запись эфира") : sleep
        }
        return tr("Запись эфира")
    }
}

/// The moon for the sleep timer, a red dot for the recording.
struct TimerIcon: View {
    let state: VolnaActivity.ContentState
    let accent: Color

    var body: some View {
        if state.sleepAt != nil || state.afterSong {
            Image(systemName: "moon.zzz.fill").foregroundStyle(accent)
        } else {
            Image(systemName: "record.circle").foregroundStyle(.red)
        }
    }
}

/// The time left to sleep, or the time recorded.
struct TimerCount: View {
    let state: VolnaActivity.ContentState

    var body: some View {
        if let end = state.sleepAt, end > Date() {
            Text(timerInterval: Date()...end, countsDown: true).multilineTextAlignment(.trailing)
        } else if state.afterSong {
            Image(systemName: "music.note")
        } else if let since = state.recordingSince {
            Text(since, style: .timer).multilineTextAlignment(.trailing).foregroundStyle(.red)
        }
    }
}

struct TimerActivityView: View {
    let state: VolnaActivity.ContentState
    let accent: Color

    var body: some View {
        HStack(spacing: 14) {
            TimerIcon(state: state, accent: accent).font(.system(size: 30))
            VStack(alignment: .leading, spacing: 2) {
                Text(TimerText.label(state)).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                if !state.title.isEmpty {
                    Text(state.title).font(.system(size: 13)).foregroundStyle(.white.opacity(0.7)).lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            TimerCount(state: state).font(.system(size: 30, weight: .semibold).monospacedDigit()).foregroundStyle(.white).frame(maxWidth: 130, alignment: .trailing)
        }
    }
}
