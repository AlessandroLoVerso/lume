import ManagedSettings
import UserNotifications

/// Gestisce i pulsanti della schermata di blocco.
///
/// Un'estensione dello scudo non può aprire direttamente un'altra app, quindi i pulsanti inviano una
/// notifica: toccandola si apre Lume sul social giusto (o sul foglio "Incolla un link"), vedi LumeApp.swift.
final class ShieldActionExtension: ShieldActionDelegate {
    /// Identificativo fisso: una nuova notifica sostituisce la precedente invece di accumularsi.
    private static let notificationID = "lume.shield.open"

    override func handle(action: ShieldAction,
                         for application: ApplicationToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        // Solo l'abbinamento esplicito: è lo stesso criterio della schermata ("<social> ti aspetta in Lume").
        let platformID = AppPairing.platformID(for: application)
        respond(to: action, platformID: platformID, completionHandler: completionHandler)
    }

    override func handle(action: ShieldAction,
                         for webDomain: WebDomainToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(to: action, platformID: nil, completionHandler: completionHandler)
    }

    override func handle(action: ShieldAction,
                         for category: ActivityCategoryToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        respond(to: action, platformID: nil, completionHandler: completionHandler)
    }

    private func respond(to action: ShieldAction,
                         platformID: String?,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        let content = UNMutableNotificationContent()
        content.sound = .default
        switch action {
        case .primaryButtonPressed:
            if let platformID, let platform = Platform(rawValue: platformID) {
                content.title = "\(platform.title) è pronto in Lume"
                content.body = "Tocca qui: lo trovi acceso, senza Reels e Shorts."
                content.userInfo = ["lume.open": platform.rawValue]
            } else {
                content.title = "Lume è accesa"
                content.body = "Tocca qui per continuare con calma, senza il loop."
            }
        case .secondaryButtonPressed:
            content.title = "Incolla un link"
            content.body = "Tocca qui e incollalo: Lume lo apre già filtrato."
            content.userInfo = ["lume.action": "link"]
        @unknown default:
            completionHandler(.close)
            return
        }
        let request = UNNotificationRequest(
            identifier: Self.notificationID,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        UNUserNotificationCenter.current().add(request) { _ in
            completionHandler(.close)
        }
    }
}
