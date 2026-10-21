import SwiftUI
import UIKit

/// Colori, misure e caratteri di Lume.
/// Accento ambra (la "luce" di Lume), fondi caldi, segue il tema chiaro/scuro del telefono.
enum Theme {
    // MARK: Colori
    static let accent = Color(light: 0xE08A12, dark: 0xFFB547)
    /// Testo e icone sopra l'accento.
    static let onAccent = Color(light: 0xFFFFFF, dark: 0x2A1A00)
    static let accentSoft = Color(light: 0xFCEBD0, dark: 0x3A2A12)

    static let background = Color(light: 0xFBF8F3, dark: 0x100F0E)
    static let surface = Color(light: 0xFFFFFF, dark: 0x1C1A18)
    static let surfaceRaised = Color(light: 0xF4EFE7, dark: 0x272421)
    static let border = Color(light: 0xECE5DA, dark: 0x2F2B27)

    static let textPrimary = Color(light: 0x1F1A14, dark: 0xF6F1EA)
    static let textSecondary = Color(light: 0x7A7066, dark: 0xA79E94)
    static let textTertiary = Color(light: 0xA89E92, dark: 0x6F675F)

    static let success = Color(light: 0x2F9E6B, dark: 0x5BD39A)
    static let danger = Color(light: 0xD8483B, dark: 0xFF7A6B)
    /// Routine e Modalità notte.
    static let night = Color(light: 0x4B4A8F, dark: 0x9C9AF5)
    static let nightSoft = Color(light: 0xE7E6F7, dark: 0x23224A)

    // MARK: Misure
    enum Radius {
        static let card: CGFloat = 24
        static let tile: CGFloat = 16
        static let control: CGFloat = 14
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    // MARK: Animazioni
    static let spring = Animation.spring(response: 0.42, dampingFraction: 0.82)
    static let quick = Animation.snappy(duration: 0.22)
}

extension Font {
    /// Titoli grandi (saluto in Home, onboarding).
    static let lumeLargeTitle = Font.system(size: 34, weight: .bold, design: .rounded)
    static let lumeTitle = Font.system(size: 24, weight: .bold, design: .rounded)
    static let lumeHeadline = Font.system(size: 17, weight: .semibold, design: .rounded)
    static let lumeBody = Font.system(size: 16, weight: .regular)
    static let lumeCaption = Font.system(size: 13, weight: .medium)
    /// Numeri grandi (minuti, contatori), con cifre a larghezza fissa.
    static func lumeNumber(_ size: CGFloat = 44) -> Font {
        .system(size: size, weight: .bold, design: .rounded).monospacedDigit()
    }
}

extension Color {
    /// Colore che cambia con il tema: `light` e `dark` in esadecimale (0xRRGGBB).
    init(light: UInt32, dark: UInt32) {
        self.init(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    init(hex: UInt32) {
        self.init(UIColor(hex: hex))
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}
