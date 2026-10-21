import SwiftUI

// MARK: - Schede

/// Superficie arrotondata su cui poggiano i contenuti (statistiche, impostazioni, liste).
struct LumeCardModifier: ViewModifier {
    var padding: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
    }
}

extension View {
    func lumeCard(padding: CGFloat = 18) -> some View { modifier(LumeCardModifier(padding: padding)) }

    /// Sfondo caldo a tutto schermo per le schermate di Lume.
    func lumeScreenBackground() -> some View {
        background(Theme.background.ignoresSafeArea())
    }
}

/// Etichetta piccola sopra una sezione ("OGGI", "LE TUE APP").
struct SectionLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .tracking(0.8)
            .foregroundStyle(Theme.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Pulsanti

/// Pulsante principale: capsula ambra a tutta larghezza, con vibrazione al tocco.
struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = Theme.accent
    var foreground: Color = Theme.onAccent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold, design: .rounded))
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(color, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(Theme.quick, value: configuration.isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, pressed in pressed }
    }
}

/// Pulsante secondario: capsula tenue, stesso ingombro del principale.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold, design: .rounded))
            .foregroundStyle(Theme.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Theme.surfaceRaised, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Theme.quick, value: configuration.isPressed)
    }
}

/// Pulsante che si "schiaccia" leggermente: per schede e tessere toccabili.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Theme.quick, value: configuration.isPressed)
    }
}

// MARK: - Icone dei social

/// Tessera arrotondata con il colore del social e il suo simbolo.
/// Niente loghi ufficiali: un simbolo di sistema o una monogramma.
struct PlatformGlyph: View {
    let platform: Platform
    var size: CGFloat = 44

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
            .fill(platform.brandGradient)
            .frame(width: size, height: size)
            .overlay {
                switch platform.glyph {
                case .symbol(let name):
                    Image(systemName: name)
                        .font(.system(size: size * 0.44, weight: .semibold))
                        .foregroundStyle(platform.glyphColor)
                case .text(let text):
                    Text(text)
                        .font(.system(size: size * 0.46, weight: .heavy, design: .rounded))
                        .foregroundStyle(platform.glyphColor)
                }
            }
            .accessibilityHidden(true)
    }
}

// MARK: - Logo

/// Il "sole" di Lume: un disco ambra con un alone che respira piano.
struct LumeLogo: View {
    var size: CGFloat = 72
    var animated = true

    @State private var glow = false

    var body: some View {
        ZStack {
            Circle()
                .fill(Theme.accent.opacity(0.25))
                .frame(width: size * 1.6, height: size * 1.6)
                .blur(radius: size * 0.25)
                .scaleEffect(glow ? 1.08 : 0.92)
            Circle()
                .fill(
                    RadialGradient(colors: [Color(hex: 0xFFD27A), Theme.accent],
                                   center: .init(x: 0.35, y: 0.3), startRadius: 0, endRadius: size * 0.7)
                )
                .frame(width: size, height: size)
            Image(systemName: "leaf.fill")
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(.white.opacity(0.95))
                .rotationEffect(.degrees(-12))
        }
        .accessibilityHidden(true)
        .onAppear {
            guard animated else { return }
            withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) { glow = true }
        }
    }
}

// MARK: - Numeri

/// Minuti in forma breve e leggibile: "42 min", "1 h 05".
enum DurationText {
    static func short(_ seconds: Double) -> String {
        let minutes = Int((seconds / 60).rounded())
        if minutes < 60 { return "\(minutes) min" }
        return String(format: "%d h %02d", minutes / 60, minutes % 60)
    }
}
