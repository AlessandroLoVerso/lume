import SwiftUI
import UIKit

/// Colori locali: l'estensione non vede il Theme dell'app.
enum LAColor {
    /// Ambra di Lume: 0xE08A12 in chiaro, 0xFFB547 in scuro.
    static let amber = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(hex: 0xFFB547) : UIColor(hex: 0xE08A12)
    })
    /// Ambra chiara per la Dynamic Island (sempre su fondo nero).
    static let amberOnBlack = Color(UIColor(hex: 0xFFB547))
    /// Fondo caldo della schermata di blocco.
    static let background = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(hex: 0x1F1A14, alpha: 0.85)
            : UIColor(hex: 0xFFF6E8, alpha: 0.9)
    })
}

private extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

enum LAText {
    static let title = "Modalità post"
    static let caption = "Le app originali si richiudono tra"
    static let stale = "Le app sono di nuovo bloccate"
}

/// Foglia in un cerchio ambra.
struct LeafGlyph: View {
    var size: CGFloat = 44
    var tint: Color = LAColor.amber

    var body: some View {
        ZStack {
            Circle().fill(tint.opacity(0.18))
            Circle().strokeBorder(tint.opacity(0.35), lineWidth: 1)
            Image(systemName: "leaf.fill")
                .font(.system(size: size * 0.45, weight: .semibold))
                .foregroundStyle(tint)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

extension PostModeAttributes {
    /// Intervallo valido per timer e barra, anche se l'orario di fine è stato spostato.
    func interval(endsAt: Date) -> ClosedRange<Date> {
        let start = min(startedAt, endsAt)
        return start...max(endsAt, start.addingTimeInterval(1))
    }
}
