import SwiftUI
import UIKit
import WebKit

/// Una web view per social e account, con login persistente e filtri iniettati.
@MainActor
final class WebModel: NSObject, ObservableObject {
    let platform: Platform
    let account: SocialAccount
    let webView: WKWebView

    @Published private(set) var canGoBack = false
    @Published private(set) var isLoading = false
    @Published private(set) var progress: Double = 0
    /// Il sito dice che questo browser non è supportato (succede con Snapchat).
    @Published private(set) var isUnsupported = false
    /// Finestra aperta dalla pagina con `window.open` (es. "Accedi con Google"): la mostriamo in un foglio.
    @Published var popup: PopupWindow?
    /// Colore della pagina (theme-color o sfondo): la barra in alto lo riprende, così sembra l'app vera.
    @Published private(set) var pageColor: Color?
    /// La pagina è scura: pillola e indicatore in basso passano ai colori chiari.
    @Published private(set) var pageIsDark = false
    /// Contenuti bloccati o nascosti da quando il social è aperto (pillola in alto).
    @Published private(set) var sessionBlocked = 0

    private var observations: [NSKeyValueObservation] = []
    /// Reel appena trasformati in post (/reel/ID → /p/ID): se Instagram rimanda indietro al reel,
    /// lo lasciamo passare invece di girare in tondo.
    private var recentReelConversions: [String: Date] = [:]

    init(platform: Platform, account: SocialAccount) {
        self.platform = platform
        self.account = account

        let config = WKWebViewConfiguration()
        config.websiteDataStore = AccountStore.shared.dataStore(for: account)   // cookie salvati: resti collegato
        config.allowsInlineMediaPlayback = true            // video nella pagina, non a schermo intero
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        // Senza il token "Safari" alcuni siti servono una versione ridotta o spingono verso l'app.
        config.applicationNameForUserAgent = "Version/18.0 Mobile/15E148 Safari/604.1"

        webView = WKWebView(frame: .zero, configuration: config)
        super.init()

        webView.customUserAgent = platform.customUserAgent
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = .clear
        // Permette di ispezionare la pagina da Safari sul Mac (Sviluppo → il tuo iPhone → Lume).
        webView.isInspectable = true

        let refresh = UIRefreshControl()
        refresh.addTarget(self, action: #selector(pullToRefresh(_:)), for: .valueChanged)
        webView.scrollView.refreshControl = refresh

        // Messaggi dagli script (contenuti bloccati, browser non supportato).
        config.userContentController.add(ScriptMessageProxy(self), name: "lume")
        installScripts()

        observations = [
            webView.observe(\.canGoBack, options: [.initial, .new]) { [weak self] webView, _ in
                Task { @MainActor in self?.canGoBack = webView.canGoBack }
            },
            webView.observe(\.isLoading, options: [.initial, .new]) { [weak self] webView, _ in
                Task { @MainActor in self?.isLoading = webView.isLoading }
            },
            webView.observe(\.estimatedProgress, options: [.initial, .new]) { [weak self] webView, _ in
                Task { @MainActor in self?.progress = webView.estimatedProgress }
            },
            // Il sito cambia tema (chiaro/scuro, pagine diverse): si rilegge lo sfondo.
            webView.observe(\.themeColor, options: [.new]) { [weak self] webView, _ in
                Task { @MainActor in self?.updatePageColor() }
            },
        ]

        NotificationCenter.default.addObserver(
            self, selector: #selector(settingsChanged(_:)), name: .lumeSettingsChanged, object: nil
        )

        webView.load(URLRequest(url: platform.home))
    }

    /// Apre un indirizzo preciso (link incollato, widget, notifica).
    func load(_ url: URL) {
        isUnsupported = false
        webView.load(URLRequest(url: url))
    }

    /// Una nuova sessione a schermo intero: il contatore della pillola riparte da zero.
    func startSession() {
        sessionBlocked = 0
    }

    /// Il colore che si vede davvero: lo sfondo calcolato della pagina. (La web view è trasparente,
    /// quindi underPageBackgroundColor non serve, e il theme-color dei siti a volte mente:
    /// Reddit lo dichiara nero su una pagina bianca.)
    private func updatePageColor() {
        let script = """
        (() => {
          const bg = (el) => el ? getComputedStyle(el).backgroundColor : '';
          const clear = (c) => !c || c === 'transparent' || /rgba\\(.*,\\s*0\\)$/.test(c);
          const b = bg(document.body), h = bg(document.documentElement);
          return clear(b) ? (clear(h) ? '' : h) : b;
        })()
        """
        webView.evaluateJavaScript(script) { [weak self] result, _ in
            Task { @MainActor in self?.applyPageColor(css: result as? String ?? "") }
        }
    }

    private func applyPageColor(css: String) {
        // "rgb(255, 255, 255)" o "rgba(0, 0, 0, 0.9)"; vuoto = sfondo predefinito del browser.
        let numbers = css.split(whereSeparator: { !"0123456789.".contains($0) }).compactMap { Double($0) }
        guard numbers.count >= 3 else {
            pageColor = nil
            pageIsDark = webView.traitCollection.userInterfaceStyle == .dark
            return
        }
        let (r, g, b) = (numbers[0] / 255, numbers[1] / 255, numbers[2] / 255)
        pageColor = Color(red: r, green: g, blue: b)
        pageIsDark = 0.299 * r + 0.587 * g + 0.114 * b < 0.5
    }

    func goHome() {
        isUnsupported = false
        webView.load(URLRequest(url: platform.home))
    }

    func goBack() {
        if webView.canGoBack { webView.goBack() }
    }

    func reload() {
        isUnsupported = false
        webView.reload()
    }

    /// Ferma video e audio (inizio di una routine): niente YouTube che suona sotto la schermata calma.
    func pauseMedia() {
        webView.pauseAllMediaPlayback(completionHandler: nil)
    }

    func closePopup() {
        popup = nil
    }

    private func installScripts() {
        let controller = webView.configuration.userContentController
        controller.removeAllUserScripts()
        controller.addUserScript(WKUserScript(
            source: ScriptBuilder.source(for: platform),
            injectionTime: .atDocumentStart,   // prima che la pagina disegni qualcosa
            forMainFrameOnly: true
        ))
    }

    @objc private func settingsChanged(_ note: Notification) {
        if let target = note.userInfo?["platform"] as? String, target != platform.rawValue { return }
        installScripts()
        webView.reload()
    }

    @objc private func pullToRefresh(_ sender: UIRefreshControl) {
        reload()
    }

    private func endRefreshing() {
        webView.scrollView.refreshControl?.endRefreshing()
    }

    // MARK: - Messaggi dagli script

    fileprivate func receive(_ body: Any) {
        guard let message = body as? [String: Any], let type = message["type"] as? String else { return }
        switch type {
        case "blocked":
            let what = message["what"] as? String ?? "Pagina"
            // Un reel aperto come post o uno Short come video li hai scelti tu: non sono "tolti".
            if !Self.isConversion(what) {
                UsageStore.shared.recordBlocked(platform)
                sessionBlocked += 1
            }
            ToastCenter.shared.show(Self.blockedText(what: what), symbol: "leaf.fill")
        case "hidden":
            let count = (message["count"] as? NSNumber)?.intValue ?? 0
            if count > 0 {
                UsageStore.shared.recordHidden(platform, count: count)
                sessionBlocked += count
            }
        case "unsupported":
            withAnimation(Theme.spring) { isUnsupported = true }
        default:
            break
        }
    }

    /// Contenuti trasformati (reel → post, Short → video), non tolti.
    static func isConversion(_ what: String) -> Bool { what == "ReelPost" || what == "Short" }

    /// Testo dell'avviso quando uno script blocca una pagina.
    static func blockedText(what: String) -> String {
        switch what {
        case "Short": return "Short aperto come video normale"
        case "ReelPost": return "Reel aperto come post normale"
        case "Pagina": return "Pagina non disponibile in Lume"
        default: return "Niente \(what) in Lume"
        }
    }
}

// MARK: - Navigazione

extension WebModel: WKNavigationDelegate {
    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        guard let url = navigationAction.request.url else { return .allow }

        // Iframe e risorse interne: lasciamo fare alla pagina.
        let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? true
        let scheme = url.scheme?.lowercased() ?? ""
        if !isMainFrame && (scheme == "http" || scheme == "https") { return .allow }

        switch Rules.decide(url, on: platform, options: LumeSettings.ruleOptions) {
        case .allow:
            return .allow
        case .redirect(let target):
            if platform == .instagram, let id = Rules.instagramReelID(url.path) {
                if let last = recentReelConversions[id], Date.now.timeIntervalSince(last) < 5 {
                    return .allow   // Instagram ha rimandato al reel: niente giro in tondo.
                }
                recentReelConversions[id] = .now
            }
            let what = Rules.label(forRedirectOf: url, on: platform)
            if !Self.isConversion(what) {
                UsageStore.shared.recordBlocked(platform)
                sessionBlocked += 1
            }
            ToastCenter.shared.show(Self.blockedText(what: what), symbol: "leaf.fill")
            Task { @MainActor in webView.load(URLRequest(url: target)) }
            return .cancel
        case .openExternally:
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            return .cancel
        case .cancel:
            return .cancel
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        endRefreshing()
        updatePageColor()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        endRefreshing()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        endRefreshing()
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }
}

// MARK: - Finestre nuove (target="_blank", window.open)

extension WebModel: WKUIDelegate {
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard navigationAction.targetFrame == nil else { return nil }
        // Un link con target="_blank" si apre nella stessa web view
        // (e passa comunque dalle regole di decidePolicyFor).
        if navigationAction.navigationType == .linkActivated {
            webView.load(navigationAction.request)
            return nil
        }
        // window.open dagli script (accessi con Google, Apple, Facebook): serve una finestra vera,
        // collegata alla pagina che l'ha aperta, altrimenti il login non torna indietro.
        let child = WKWebView(frame: .zero, configuration: configuration)
        child.customUserAgent = webView.customUserAgent
        child.uiDelegate = self
        child.navigationDelegate = popupNavigation
        child.isInspectable = true
        popup = PopupWindow(webView: child)
        return child
    }

    func webViewDidClose(_ webView: WKWebView) {
        if webView === popup?.webView { popup = nil }
    }
}

/// Finestra secondaria aperta dalla pagina (di solito un login).
struct PopupWindow: Identifiable {
    let id = UUID()
    let webView: WKWebView
}

/// Nelle finestre di login vanno bene tutti gli indirizzi web; gli schemi delle app (instagram://…) no.
private let popupNavigation = PopupNavigation()

private final class PopupNavigation: NSObject, WKNavigationDelegate {
    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        let scheme = navigationAction.request.url?.scheme?.lowercased() ?? ""
        return ["http", "https", "about", "blob", "data"].contains(scheme) ? .allow : .cancel
    }
}

/// `WKUserContentController` trattiene il suo gestore: un proxy debole evita il ciclo con `WebModel`.
private final class ScriptMessageProxy: NSObject, WKScriptMessageHandler {
    weak var model: WebModel?

    init(_ model: WebModel) { self.model = model }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        let body = message.body
        Task { @MainActor [weak model] in model?.receive(body) }
    }
}

// MARK: - Modelli vivi

/// Tiene viva una web view per social (con l'account attivo), così cambiando scheda
/// la pagina resta dov'era.
@MainActor
final class WebModelStore {
    static let shared = WebModelStore()

    private var models: [Platform: WebModel] = [:]
    private var cleanedOrphans = false

    func model(for platform: Platform) -> WebModel {
        let account = AccountStore.shared.activeAccount(for: platform)
        if let model = models[platform], model.account.id == account.id { return model }
        let model = WebModel(platform: platform, account: account)
        models[platform] = model
        cleanOrphansOnce()
        return model
    }

    /// Dati di account eliminati rimasti sul telefono: si puliscono una volta, a WebKit già avviato
    /// (chiedere l'elenco degli archivi prima della prima web view manda WebKit in crash).
    private func cleanOrphansOnce() {
        guard !cleanedOrphans else { return }
        cleanedOrphans = true
        Task {
            try? await Task.sleep(for: .seconds(5))
            await AccountStore.shared.removeOrphanedData()
        }
    }

    /// Rilascia la web view di un account, se è quella tenuta viva.
    func discardAccount(_ id: UUID, of platform: Platform) {
        if models[platform]?.account.id == id { discard(platform) }
    }

    /// Rilascia la web view di un social (account eliminato, social spento).
    func discard(_ platform: Platform) {
        models[platform]?.webView.configuration.userContentController.removeScriptMessageHandler(forName: "lume")
        models[platform] = nil
    }
}

// MARK: - Vista SwiftUI

struct WebView: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
