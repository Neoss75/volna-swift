import SwiftUI

/// A song to make a card of, with a line of its lyrics or without: one of the library, or what a station plays.
struct ShareRequest: Identifiable, Equatable {
    let id = UUID()
    var track: UUID?
    var quote: String?
    var radio: RadioShare?
}

/// The song on the radio as it is now: its found cover, or else the station's logo.
struct RadioShare: Equatable {
    let title: String
    let artist: String
    let station: Station
    let cover: UIImage?
}

/// What the card shows as its picture.
private struct CardArt: View {
    let track: Track?
    let radio: RadioShare?
    let corner: CGFloat
    let letter: CGFloat

    var body: some View {
        if let radio {
            if let c = radio.cover {
                Color.clear.overlay { Image(uiImage: c).resizable().scaledToFill() }
                    .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            } else {
                StationLogo(station: radio.station, corner: corner, letter: letter)
            }
        } else {
            CoverView(track: track, corner: corner, letter: letter)
        }
    }
}

/// The picture of a song for stories and messengers: the blurred cover behind, the cover, the title, a line of the lyrics
/// and the name of the player. Drawn on the phone, nothing is sent anywhere until you share it yourself.
struct ShareCard: View {
    var track: Track?
    var radio: RadioShare?
    let quote: String?
    let accent: Color

    private var title: String { radio?.title ?? track?.title ?? "" }
    private var artist: String { radio?.artist ?? track?.artist ?? "" }

    static let size = CGSize(width: 1080, height: 1920)

    var body: some View {
        ZStack {
            Color.black
            CardArt(track: track, radio: radio, corner: 0, letter: 200)
                .frame(width: Self.size.width, height: Self.size.height)
                .blur(radius: 80)
                .opacity(0.75)
            LinearGradient(colors: [.black.opacity(0.15), .black.opacity(0.65)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 0) {
                Spacer(minLength: 0)
                CardArt(track: track, radio: radio, corner: 56, letter: 260)
                    .frame(width: 860, height: 860)
                    .shadow(color: .black.opacity(0.45), radius: 50, y: 24)
                    .frame(maxWidth: .infinity)
                Spacer().frame(height: 90)
                Text(title)
                    .font(.system(size: 76, weight: .bold).width(.expanded))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                if !artist.isEmpty {
                    Text(artist)
                        .font(.system(size: 46, weight: .medium))
                        .foregroundStyle(.white.opacity(0.8))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.top, 10)
                }
                // heard on the radio: where
                if let radio, radio.title != radio.station.name {
                    Label(tr("в эфире «{}»", radio.station.name), systemImage: "dot.radiowaves.left.and.right")
                        .font(.system(size: 36, weight: .semibold))
                        .foregroundStyle(accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.top, 24)
                }
                if let quote, !quote.isEmpty {
                    HStack(alignment: .top, spacing: 26) {
                        RoundedRectangle(cornerRadius: 4).fill(accent).frame(width: 8)
                        Text("«" + quote + "»")
                            .font(.system(size: 50, weight: .semibold).italic())
                            .foregroundStyle(.white)
                            .lineLimit(3)
                            .minimumScaleFactor(0.6)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 60)
                }
                Spacer(minLength: 0)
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

    @MainActor
    static func image(_ track: Track?, radio: RadioShare? = nil, quote: String?, accent: Color) -> UIImage? {
        let r = ImageRenderer(content: ShareCard(track: track, radio: radio, quote: quote, accent: accent))
        r.scale = 1
        return r.uiImage
    }
}

/// The card with a "share" button: the system window sends it to a messenger, a story or "Photos".
struct ShareCardSheet: View {
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var settings: Settings
    @Environment(\.dismiss) private var dismiss
    let request: ShareRequest
    @State private var withQuote = true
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
                } else {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
                if request.quote != nil {
                    Toggle(tr("Строка из текста песни"), isOn: $withQuote)
                        .font(.system(size: 15, weight: .semibold))
                        .padding(.horizontal, 4)
                }
                if let image, let name = request.radio?.title ?? library.track(request.track)?.title {
                    ShareLink(item: Image(uiImage: image), preview: SharePreview(name, image: Image(uiImage: image))) {
                        Label(tr("Поделиться"), systemImage: "square.and.arrow.up")
                            .font(.system(size: 16, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(settings.accent)
                }
            }
            .padding(20)
            .navigationTitle(tr("Карточка песни"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Закрыть")) { dismiss() } }
            }
        }
        .presentationDetents([.large])
        .preferredColorScheme(settings.colorScheme)
        .task(id: withQuote) { draw() }
    }

    private func draw() {
        if let radio = request.radio { return image = ShareCard.image(nil, radio: radio, quote: nil, accent: settings.accent) }
        guard let t = library.track(request.track) else { return }
        image = ShareCard.image(t, quote: withQuote ? request.quote : nil, accent: settings.accent)
    }
}
