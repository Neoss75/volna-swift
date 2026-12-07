import SwiftUI

/// The songs Shazam recognised on the radio: a tap opens the song in Apple Music or Shazam.
struct HeardView: View {
    @EnvironmentObject private var settings: Settings
    @ObservedObject private var heard = HeardSongs.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var confirmClear = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text(tr("Распознанные песни")).font(.display(18, .semibold)).foregroundStyle(Theme.fg)
                Text("\(heard.all.count)").font(.mono(12)).foregroundStyle(Theme.muted)
                Spacer()
                if !heard.all.isEmpty {
                    Button { confirmClear = true } label: {
                        Image(systemName: "trash").font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.danger).frame(width: 26, height: 26)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .accessibilityLabel(tr("Очистить список"))
                }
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
            if heard.all.isEmpty {
                Spacer()
                Image(systemName: "shazam.logo").font(.system(size: 44)).foregroundStyle(settings.accent)
                Text(tr("Здесь появятся песни, которые вы распознали на радио значком Shazam рядом с названием станции."))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(24)
                Spacer()
            } else {
                List {
                    ForEach(heard.all) { s in
                        Button { if let u = s.link { openURL(u) } } label: { row(s) }
                            .buttonStyle(.plain)
                            .listRowBackground(Color.clear)
                            .listRowSeparatorTint(Theme.line)
                            .contextMenu {
                                Button(tr("Скопировать название"), systemImage: "doc.on.doc") {
                                    UIPasteboard.general.string = [s.artist, s.title].filter { !$0.isEmpty }.joined(separator: " — ")
                                }
                                Button(tr("Удалить"), systemImage: "trash", role: .destructive) { heard.remove([s.id]) }
                            }
                    }
                    .onDelete { heard.remove(Set($0.map { heard.all[$0].id })) }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                Text(tr("Нажатие открывает песню в Apple Music или Shazam. Смахните влево, чтобы удалить."))
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
            }
        }
        .glassPanel()
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .preferredColorScheme(settings.colorScheme)
        .tint(settings.accent)
        .confirmationDialog(tr("Очистить список распознанных песен?"), isPresented: $confirmClear, titleVisibility: .visible) {
            Button(tr("Очистить список"), role: .destructive) { heard.clear() }
        }
    }

    private func row(_ s: HeardSong) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "shazam.logo.fill").font(.system(size: 26)).foregroundStyle(settings.accent).frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(s.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.fg)
                if !s.artist.isEmpty { Text(s.artist).font(.system(size: 13)).foregroundStyle(Theme.muted) }
                Text(([s.station].compactMap { $0 } + [s.date.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(Lang.current.locale))]).joined(separator: " · "))
                    .font(.mono(11))
                    .foregroundStyle(Theme.muted)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            Image(systemName: "arrow.up.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.muted)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}
