import SwiftUI

/// «What was just playing?»: the songs of the last minutes, newest first; a tap opens one in Apple Music or Shazam.
struct RecentView: View {
    let answer: RecentAnswer
    @EnvironmentObject private var settings: Settings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text(tr("Что только что играло")).font(.display(18, .semibold)).foregroundStyle(Theme.fg)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.fg).frame(width: 26, height: 26)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .accessibilityLabel(tr("Закрыть"))
            }
            .padding(.horizontal, 16)
            .padding(.top, 18)
            .padding(.bottom, 10)
            Divider().overlay(Theme.line)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(answer.songs) { s in
                        Button { if let u = s.song.link { openURL(u) } } label: { row(s) }
                            .buttonStyle(.plain)
                        Divider().overlay(Theme.line)
                    }
                }
                .padding(.horizontal, 16)
            }
            Text(answer.songs.first?.fromStation == true
                 ? tr("Названия прислала сама станция. Нажатие открывает песню в Apple Music.")
                 : tr("Shazam послушал последние полторы минуты эфира, которые Волна держит в памяти. Песни добавлены в «Распознанные песни»."))
                .font(.system(size: 12))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
        }
        .glassPanel()
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .preferredColorScheme(settings.colorScheme)
        .tint(settings.accent)
    }

    private func row(_ s: RecentSong) -> some View {
        HStack(spacing: 12) {
            Image(systemName: s.fromStation ? "dot.radiowaves.left.and.right" : "shazam.logo.fill")
                .font(.system(size: 24)).foregroundStyle(settings.accent).frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(s.song.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.fg)
                if !s.song.artist.isEmpty { Text(s.song.artist).font(.system(size: 13)).foregroundStyle(Theme.muted) }
            }
            .lineLimit(1)
            Spacer(minLength: 8)
            Text(RecentSongs.when(s.ago)).font(.mono(11)).foregroundStyle(s.ago < 20 ? settings.accent : Theme.muted)
            Image(systemName: "arrow.up.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.muted)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}
