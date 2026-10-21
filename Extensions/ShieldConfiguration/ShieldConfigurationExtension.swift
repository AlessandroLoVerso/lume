import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Disegna la schermata che compare aprendo un'app bloccata.
///
/// Fondo ambra scuro (la "luce di sera" di Lume) con l'icona di Lume, "<social> ti aspetta in Lume" (solo per le app
/// abbinate), "Vai su Lume" e "Incolla un link". Il tocco lo gestisce
/// LumeShieldAction, che manda una notifica: Screen Time non può aprire altre app direttamente.
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    private enum Palette {
        /// Marrone ambrato profondo, come una stanza illuminata da una lampada: mai nero puro.
        static let background = UIColor(hex: 0x2B1D0E)
        static let title = UIColor(hex: 0xFFF3E0)
        static let subtitle = UIColor(hex: 0xD9BF9A)
        static let accent = UIColor(hex: 0xFFB547)
        static let onAccent = UIColor(hex: 0x2A1A00)
        static let secondary = UIColor(hex: 0xFFD08A)
    }

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        configuration(for: application)
    }

    override func configuration(shielding application: Application,
                                in category: ActivityCategory) -> ShieldConfiguration {
        // Il pulsante riceve solo il token della categoria: non può sapere quale social aprire.
        paused(name: genericName(for: application))
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        configuration(for: webDomain)
    }

    override func configuration(shielding webDomain: WebDomain,
                                in category: ActivityCategory) -> ShieldConfiguration {
        configuration(for: webDomain)
    }

    // MARK: - Risoluzione del social

    /// "<social> ti aspetta in Lume" solo se il pulsante saprà aprire lo stesso social, cioè con un
    /// abbinamento esplicito (il pulsante riceve solo il token). Altrimenti la schermata generica.
    private func configuration(for application: Application) -> ShieldConfiguration {
        if let token = application.token,
           let paired = AppPairing.platformID(for: token),
           let platform = Platform(rawValue: paired) {
            return social(platform)
        }
        return paused(name: genericName(for: application))
    }

    /// Nome per la schermata generica: il social indovinato, altrimenti il nome dell'app.
    private func genericName(for application: Application) -> String {
        if let guessed = AppPairing.guess(bundleIdentifier: application.bundleIdentifier,
                                          name: application.localizedDisplayName),
           let platform = Platform(rawValue: guessed) {
            return platform.title
        }
        return application.localizedDisplayName ?? "Questa app"
    }

    /// Il pulsante riceve solo il token del dominio e manda la notifica generica: anche qui la schermata generica.
    private func configuration(for webDomain: WebDomain) -> ShieldConfiguration {
        if let domain = webDomain.domain,
           let url = URL(string: "https://\(domain)"),
           let platform = Platform.from(url: url) {
            return paused(name: platform.title)
        }
        return paused(name: webDomain.domain ?? "Questo sito")
    }

    // MARK: - Schermate

    private func social(_ platform: Platform) -> ShieldConfiguration {
        make(title: "\(platform.title) ti aspetta in Lume",
             subtitle: "Messaggi e profili ci sono tutti. Il loop dei video, no.",
             primary: "Vai su Lume")
    }

    private func paused(name: String) -> ShieldConfiguration {
        make(title: "\(name) si sta riposando",
             subtitle: "Se ti serve davvero, passa da Lume: è la strada più leggera.",
             primary: "Vai su Lume")
    }

    private func make(title: String, subtitle: String, primary: String) -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: nil,
            backgroundColor: Palette.background,
            icon: Self.icon,
            title: ShieldConfiguration.Label(text: title, color: Palette.title),
            subtitle: ShieldConfiguration.Label(text: subtitle, color: Palette.subtitle),
            primaryButtonLabel: ShieldConfiguration.Label(text: primary, color: Palette.onAccent),
            primaryButtonBackgroundColor: Palette.accent,
            secondaryButtonLabel: ShieldConfiguration.Label(text: "Incolla un link", color: Palette.secondary)
        )
    }

    /// L'icona di Lume con gli angoli arrotondati come sulla schermata Home.
    private static let icon: UIImage? = {
        guard let image = UIImage(named: "LumeIcon") else { return UIImage(systemName: "leaf.fill") }
        let size = CGSize(width: 120, height: 120)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            let rect = CGRect(origin: .zero, size: size)
            UIBezierPath(roundedRect: rect, cornerRadius: size.width * 0.225).addClip()
            image.draw(in: rect)
        }
    }()
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}
