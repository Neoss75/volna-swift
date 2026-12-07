import SwiftUI

/// A song to make a card of, with a line of its lyrics or without.
struct ShareRequest: Identifiable, Equatable {
    let id = UUID()
    let track: UUID
    var quote: String?
}

/// The picture of a song for stories and messengers: the blurred cover behind, the cover, the title, a line of the lyrics
/// and the name of the player. Drawn on the phone, nothing is sent anywhere until you share it yourself.
struct ShareCard: View {
    let track: Track
    let quote: String?
    let accent: Color

    static let size = CGSize(width: 1080, height: 1920)

    var body: some View {
        ZStack {
            Color.black
            CoverView(track: track, corner: 0, letter: 200)
                .frame(width: Self.size.width, height: Self.size.height)
                .blur(radius: 80)
                .opacity(0.75)
            LinearGradient(colors: [.black.opacity(0.15), .black.opacity(0.65)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 0) {
                Spacer(minLength: 0)
                CoverView(track: track, corner: 56, letter: 260)
                    .frame(width: 860, height: 860)
                    .shadow(color: .black.opacity(0.45), radius: 50, y: 24)
                    .frame(maxWidth: .infinity)
                Spacer().frame(height: 90)
                Text(track.title)
                    .font(.system(size: 76, weight: .bold).width(.expanded))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                if !track.artist.isEmpty {
                    Text(track.artist)
                        .font(.system(size: 46, weight: .medium))
                        .foregroundStyle(.white.opacity(0.8))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.top, 10)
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
    static func image(_ track: Track, quote: String?, accent: Color) -> UIImage? {
        let r = ImageRenderer(content: ShareCard(track: track, quote: quote, accent: accent))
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
                if let image, let t = library.track(request.track) {
                    ShareLink(item: Image(uiImage: image), preview: SharePreview(t.title, image: Image(uiImage: image))) {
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
        guard let t = library.track(request.track) else { return }
        image = ShareCard.image(t, quote: withQuote ? request.quote : nil, accent: settings.accent)
    }
}
