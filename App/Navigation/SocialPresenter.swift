import SwiftUI
import UIKit

/// Un social aperto a schermo intero, eventualmente su un indirizzo preciso (link incollato, widget).
struct OpenSocial: Identifiable, Equatable {
    let id = UUID()
    let platform: Platform
    var url: URL?
}

/// Apre e chiude i social a schermo intero. Lo usano la Home, il widget (lume://),
/// le notifiche della schermata di blocco e "Incolla un link".
@MainActor
final class SocialPresenter: ObservableObject {
    static let shared = SocialPresenter()

    @Published var current: OpenSocial?
    @Published var isLinkSheetShown = false

    /// Richieste arrivate prima che la barra principale fosse sullo schermo
    /// (avvio da notifica o widget, onboarding in corso): si eseguono appena è pronta.
    private var pending: (() -> Void)?
    private var isReady = false

    /// Tempo per chiudere un foglio o la copertura prima di presentare altro.
    private let dismissDelay: Duration = .milliseconds(450)

    // MARK: - Pronto a presentare

    /// Chiamata dalla barra principale quando compare sullo schermo.
    func mainViewDidAppear() {
        isReady = true
        guard let pending else { return }
        self.pending = nil
        // Un giro di runloop: la prima presentazione subito al primo disegno può fallire.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(300))
            pending()
        }
    }

    func mainViewDidDisappear() {
        isReady = false
    }

    // MARK: - Social

    func open(_ platform: Platform, url: URL? = nil) {
        guard isReady, AppPrefs.shared.hasOnboarded else {
            pending = { [weak self] in self?.open(platform, url: url) }
            return
        }
        if !AppPrefs.shared.isEnabled(platform) { AppPrefs.shared.setEnabled(platform, true) }
        Haptics.tap()
        let next = OpenSocial(platform: platform, url: url)
        if current != nil {
            // Un altro social è già aperto: SwiftUI sostituisce la copertura.
            current = next
            return
        }
        isLinkSheetShown = false
        dismissPresentedSheet { [weak self] in self?.current = next }
    }

    func close() {
        current = nil
    }

    /// Chiude solo se è ancora aperto quel social (una chiusura animata non deve
    /// portarsi via un social aperto nel frattempo dal widget o da una notifica).
    func close(id: OpenSocial.ID) {
        if current?.id == id { current = nil }
    }

    /// Apre un link di un social dentro Lume. false se il link non è di un social supportato.
    @discardableResult
    func openLink(_ url: URL) -> Bool {
        guard let platform = Platform.from(url: url) else { return false }
        open(platform, url: url)
        return true
    }

    func showLinkSheet() {
        guard isReady, AppPrefs.shared.hasOnboarded else {
            pending = { [weak self] in self?.showLinkSheet() }
            return
        }
        // Se era rimasto "aperto" senza esserlo davvero (foglio rifiutato), si riparte da capo.
        isLinkSheetShown = false
        if current != nil {
            // Il foglio si presenta dalla barra principale: prima si chiude il social.
            current = nil
            Task { @MainActor in
                try? await Task.sleep(for: dismissDelay)
                isLinkSheetShown = true
            }
        } else {
            // Un foglio di una scheda (account, filtri…) impedirebbe di presentarlo: prima lo si chiude.
            dismissPresentedSheet { [weak self] in self?.isLinkSheetShown = true }
        }
    }

    /// lume://open/<social> · lume://link?url=<indirizzo> · lume://paste
    @discardableResult
    func handle(deepLink url: URL) -> Bool {
        guard url.scheme == "lume" else { return false }
        switch url.host {
        case "open":
            guard let id = url.pathComponents.dropFirst().first, let platform = Platform(rawValue: id) else { return false }
            open(platform)
            return true
        case "link":
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
            guard let raw = items?.first(where: { $0.name == "url" })?.value, let target = URL(string: raw) else { return false }
            return openLink(target)
        case "paste":
            showLinkSheet()
            return true
        default:
            return false
        }
    }

    // MARK: - Fogli aperti

    /// Un foglio aperto da una scheda (account, selettore di Screen Time…) impedisce di presentare
    /// la copertura: lo chiude e poi continua.
    private func dismissPresentedSheet(then action: @escaping () -> Void) {
        let root = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
            .first
        guard let presented = root?.presentedViewController else {
            action()
            return
        }
        presented.dismiss(animated: true) {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(150))
                action()
            }
        }
    }
}
