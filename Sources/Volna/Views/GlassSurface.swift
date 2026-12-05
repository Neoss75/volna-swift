import SwiftUI

/// The glass look of the panels and cards. `Settings.v.glassUI` = 0 keeps the old, solid look;
/// the bigger it is, the more one sees through to what is behind (the cover of the playing song on the main screen).
private struct GlassPanel: ViewModifier {
    @EnvironmentObject private var settings: Settings

    func body(content: Content) -> some View {
        let g = settings.v.glassUI
        if g <= 0 {
            content.background(Theme.surface.ignoresSafeArea())
        } else {
            content
                .background {
                    ZStack {
                        Rectangle().fill(.ultraThinMaterial).opacity(1 - 0.7 * g)
                        Theme.surface.opacity(1 - 0.92 * g)
                    }
                    .ignoresSafeArea()
                }
                .presentationBackground(.clear)
        }
    }
}

private struct GlassCard: ViewModifier {
    @EnvironmentObject private var settings: Settings
    let radius: CGFloat

    func body(content: Content) -> some View {
        let g = settings.v.glassUI, shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if g <= 0 {
            content.background(Theme.raise, in: shape)
        } else {
            content.background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(Theme.raise.opacity(1 - 0.8 * g))
                }
            }
        }
    }
}

/// Behind the main screen: the solid colour, or with glass the blurred cover of the playing song showing through.
struct MainBackdrop: View {
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var player: Player

    var body: some View {
        let g = settings.v.glassUI
        ZStack {
            Theme.bg
            if g > 0 {
                CoverView(track: player.current, corner: 0, thumbnail: true)
                    .blur(radius: 50)
                    .opacity(0.8 * g)
                    .transition(.opacity)
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.4), value: player.current?.id)
    }
}

extension View {
    /// The background of a sheet or a page.
    func glassPanel() -> some View { modifier(GlassPanel()) }
    /// The rounded card on a page.
    func glassCard(_ radius: CGFloat) -> some View { modifier(GlassCard(radius: radius)) }
}
