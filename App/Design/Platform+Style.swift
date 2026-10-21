import SwiftUI

/// Aspetto di ogni social in Lume (colori e simbolo). Volutamente non i loghi ufficiali.
extension Platform {
    enum Glyph {
        case symbol(String)
        case text(String)
    }

    var glyph: Glyph {
        switch self {
        case .instagram: return .symbol("camera")
        case .youtube: return .symbol("play.fill")
        case .x: return .text("𝕏")
        case .reddit: return .text("r/")
        case .facebook: return .text("f")
        case .snapchat: return .symbol("bubble.left.fill")
        }
    }

    /// Colore pieno del social, per accenti piccoli (punti, barre).
    var brandColor: Color {
        switch self {
        case .instagram: return Color(hex: 0xD62976)
        case .youtube: return Color(hex: 0xE62117)
        case .x: return Color(light: 0x14171A, dark: 0xE7E9EA)
        case .reddit: return Color(hex: 0xFF4500)
        case .facebook: return Color(hex: 0x1877F2)
        case .snapchat: return Color(hex: 0xF7D900)
        }
    }

    var brandGradient: LinearGradient {
        let colors: [Color]
        switch self {
        case .instagram: colors = [Color(hex: 0xFEDA75), Color(hex: 0xFA7E1E), Color(hex: 0xD62976), Color(hex: 0x962FBF)]
        case .youtube: colors = [Color(hex: 0xFF4E45), Color(hex: 0xD90F05)]
        case .x: colors = [Color(hex: 0x2B2F33), Color(hex: 0x0B0C0D)]
        case .reddit: colors = [Color(hex: 0xFF7A3D), Color(hex: 0xFF4500)]
        case .facebook: colors = [Color(hex: 0x4A9BFF), Color(hex: 0x1460D4)]
        case .snapchat: colors = [Color(hex: 0xFFF35C), Color(hex: 0xF7D900)]
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// Colore del simbolo sopra `brandGradient`.
    var glyphColor: Color {
        self == .snapchat ? Color(hex: 0x1A1A1A) : .white
    }

    /// Simbolo di sistema per la barra in basso.
    var tabSymbol: String {
        switch self {
        case .instagram: return "camera"
        case .youtube: return "play.rectangle"
        case .x: return "xmark"
        case .reddit: return "bubble.left.and.text.bubble.right"
        case .facebook: return "person.2"
        case .snapchat: return "bubble.left"
        }
    }
}
