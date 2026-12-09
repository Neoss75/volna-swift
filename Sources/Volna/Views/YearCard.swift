import SwiftUI

/// The year in one picture for stories and messengers: the hours, the months, the top songs, the artist, the month,
/// the time of day and the station. Drawn on the phone from the statistics, nothing is sent anywhere until you share it.
struct YearCard: View {
    let summary: Stats.Year
    /// The top song, for the blurred background; nil when it is no longer in the library.
    let cover: Track?
    let accent: Color

    static let size = ShareCard.size

    var body: some View {
        ZStack {
            Color.black
            if let cover {
                CoverView(track: cover, corner: 0, letter: 200)
                    .frame(width: Self.size.width, height: Self.size.height)
                    .blur(radius: 90)
                    .opacity(0.6)
            } else {
                LinearGradient(colors: [accent.opacity(0.55), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
            LinearGradient(colors: [.black.opacity(0.25), .black.opacity(0.75)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 0) {
                Text(tr("Итоги года").uppercased())
                    .font(.system(size: 40, weight: .bold).width(.expanded))
                    .tracking(6)
                    .foregroundStyle(accent)
                Text(String(summary.year))
                    .font(.system(size: 200, weight: .black).width(.expanded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                hours.padding(.top, 10)
                chart.padding(.top, 40)
                if !summary.songs.isEmpty {
                    Text(tr("Песни года"))
                        .font(.system(size: 38, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(.top, 60)
                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(Array(summary.songs.enumerated()), id: \.offset) { i, s in song(i, s) }
                    }
                    .padding(.top, 20)
                }
                Spacer(minLength: 40)
                Grid(horizontalSpacing: 24, verticalSpacing: 24) {
                    GridRow {
                        tile(tr("Исполнитель года"), summary.artists.first?.name ?? "—")
                        tile(tr("Лучший месяц"), summary.bestMonth.map { Stats.monthName(key: $0.key) } ?? "—")
                    }
                    GridRow {
                        tile(tr("Любимое время"), summary.dayPart?.name ?? "—")
                        if let station = summary.stations.first {
                            tile(tr("Станция года"), station.name)
                        } else {
                            tile(tr("Разных песен"), "\(summary.songCount)")
                        }
                    }
                }
                Spacer(minLength: 40)
                HStack(spacing: 16) {
                    Image(systemName: "waveform").font(.system(size: 40, weight: .bold)).foregroundStyle(accent)
                    Text(tr("Волна")).font(.system(size: 44, weight: .bold).width(.expanded)).foregroundStyle(.white)
                    Text(tr("плеер для iPhone")).font(.system(size: 32)).foregroundStyle(.white.opacity(0.65))
                }
            }
            .padding(.horizontal, 90)
            .padding(.vertical, 110)
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .environment(\.colorScheme, .dark)
    }

    /// "312 hours of music", or minutes when it is under an hour.
    private var hours: some View {
        let h = Int(summary.seconds / 3600)
        return HStack(alignment: .firstTextBaseline, spacing: 20) {
            if h > 0 {
                Text("\(h)").font(.system(size: 110, weight: .bold).width(.expanded)).foregroundStyle(.white)
                Text(pluralWord(h, tr("час музыки"), tr("часа музыки"), tr("часов музыки")))
                    .font(.system(size: 46, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
            } else {
                Text(formatSpan(summary.seconds)).font(.system(size: 90, weight: .bold).width(.expanded)).foregroundStyle(.white)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
    }

    /// Twelve bars, the best month in the accent colour.
    private var chart: some View {
        let top = max(1, summary.months.max() ?? 1)
        let best = summary.months.firstIndex(of: summary.months.max() ?? -1)
        return HStack(alignment: .bottom, spacing: 14) {
            ForEach(0..<12, id: \.self) { i in
                VStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(i == best && summary.months[i] > 0 ? accent : .white.opacity(summary.months[i] > 0 ? 0.45 : 0.15))
                        .frame(height: max(8, 150 * summary.months[i] / top))
                    Text(Self.letter(i)).font(.system(size: 26, weight: .semibold)).foregroundStyle(.white.opacity(0.6))
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 200, alignment: .bottom)
    }

    /// The first letter of a month: Я, Ф, М…
    private static func letter(_ i: Int) -> String {
        let f = DateFormatter()
        f.locale = Lang.current.locale
        let names = f.standaloneMonthSymbols ?? []
        return i < names.count ? String(names[i].prefix(1)).uppercased() : ""
    }

    private func song(_ i: Int, _ s: Stats.Year.Song) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 22) {
            Text("\(i + 1)").font(.system(size: 40, weight: .bold).monospacedDigit()).foregroundStyle(i == 0 ? accent : .white.opacity(0.5))
                .frame(width: 44, alignment: .trailing)
            VStack(alignment: .leading, spacing: 2) {
                Text(s.title.isEmpty ? "—" : s.title).font(.system(size: 42, weight: .semibold)).foregroundStyle(.white)
                if !s.artist.isEmpty {
                    Text(s.artist).font(.system(size: 32)).foregroundStyle(.white.opacity(0.65))
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
    }

    private func tile(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.system(size: 30, weight: .medium)).foregroundStyle(.white.opacity(0.65)).lineLimit(1).minimumScaleFactor(0.6)
            Text(value).font(.system(size: 46, weight: .bold)).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity, minHeight: 170, alignment: .topLeading)
        .padding(28)
        .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 36, style: .continuous))
    }

    @MainActor
    static func image(_ summary: Stats.Year, cover: Track?, accent: Color) -> UIImage? {
        let r = ImageRenderer(content: YearCard(summary: summary, cover: cover, accent: accent))
        r.scale = 1
        return r.uiImage
    }
}

/// The year card with a "share" button.
struct YearSheet: View {
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var stats: Stats
    @Environment(\.dismiss) private var dismiss
    let year: Int
    @State private var image: UIImage?

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
                        .frame(maxHeight: .infinity)
                        .accessibilityLabel(description)
                    ShareLink(item: Image(uiImage: image), preview: SharePreview(tr("Итоги {}", String(year)), image: Image(uiImage: image))) {
                        Label(tr("Поделиться"), systemImage: "square.and.arrow.up")
                            .font(.system(size: 16, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(settings.accent)
                } else {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
            }
            .padding(20)
            .navigationTitle(tr("Итоги {}", String(year)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Закрыть")) { dismiss() } }
            }
        }
        .presentationDetents([.large])
        .preferredColorScheme(settings.colorScheme)
        .task {
            stats.flush(keepTicking: true)
            let s = stats.year(year)
            image = YearCard.image(s, cover: s.songs.first?.id.flatMap { library.track($0) }, accent: settings.accent)
        }
    }

    /// The card read aloud by VoiceOver.
    private var description: String {
        let s = stats.year(year)
        var parts = [tr("Итоги {}", String(year)), formatSpan(s.seconds)]
        parts += s.songs.map { $0.artist.isEmpty ? $0.title : $0.title + ", " + $0.artist }
        if let a = s.artists.first { parts.append(tr("Исполнитель года") + ": " + a.name) }
        if let m = s.bestMonth { parts.append(tr("Лучший месяц") + ": " + Stats.monthName(key: m.key)) }
        return parts.joined(separator: ". ")
    }
}
