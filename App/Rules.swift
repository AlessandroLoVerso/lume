import Foundation

/// Regole per i caricamenti "veri" della pagina (link aperti da fuori, primo avvio,
/// redirect del server). I cambi di pagina interni alle web app (pushState) non passano
/// di qui: li gestiscono gli script in Scripts/ con le stesse regole.
enum NavigationDecision: Equatable {
    case allow
    case redirect(URL)
    case openExternally
    case cancel
}

/// Opzioni dell'utente che cambiano le regole (le stesse che leggono gli script).
struct RuleOptions: Equatable {
    var redditHidePopular = true
}

enum Rules {
    static func decide(_ url: URL, on platform: Platform, options: RuleOptions = RuleOptions()) -> NavigationDecision {
        let scheme = url.scheme?.lowercased() ?? ""

        switch scheme {
        case "http", "https":
            break
        case "about", "blob", "data", "javascript":
            return .allow
        case "mailto", "tel", "sms":
            return .openExternally
        default:
            // instagram://, youtube://, vnd.youtube:// … aprirebbero l'app originale: no.
            return .cancel
        }

        guard let host = url.host?.lowercased() else { return .allow }
        guard platform.isInternal(host: host) else { return .openExternally }

        let path = url.path

        switch platform {
        case .instagram:
            guard host.hasSuffix("instagram.com") else { return .allow }
            // Un reel singolo si apre come post normale: lo guardi, ma non c'è un "successivo".
            if let id = instagramReelID(path) {
                return .redirect(URL(string: "https://www.instagram.com/p/\(id)/")!)
            }
            // Il feed dei Reels (/reels/, /reels/audio/…) non si apre mai.
            if path == "/reels" || path.hasPrefix("/reels/") {
                return .redirect(URL(string: "https://www.instagram.com/direct/inbox/")!)
            }
            // Esplora diventa la sola ricerca, senza la griglia di contenuti.
            if path.hasPrefix("/explore") && !path.hasPrefix("/explore/search") {
                return .redirect(URL(string: "https://www.instagram.com/explore/search/")!)
            }

        case .youtube:
            guard host.hasSuffix("youtube.com") else { return .allow }
            // /shorts/ID → stesso video nel player normale, senza scorrimento verticale.
            if path.hasPrefix("/shorts/") {
                let id = path.dropFirst("/shorts/".count).split(separator: "/").first.map(String.init) ?? ""
                if !id.isEmpty, let watch = URL(string: "https://m.youtube.com/watch?v=\(id)") {
                    return .redirect(watch)
                }
                return .redirect(platform.home)
            }

        case .x:
            guard host.hasSuffix("x.com") || host.hasSuffix("twitter.com") else { return .allow }
            // Le schede "Per te" e "Tendenze" di Esplora: resta solo la ricerca.
            if path.hasPrefix("/explore/tabs/") {
                return .redirect(URL(string: "https://x.com/explore")!)
            }

        case .reddit:
            guard host.hasSuffix("reddit.com"), options.redditHidePopular else { return .allow }
            // r/popular e r/all sono il feed algoritmico di Reddit.
            let lower = path.lowercased()
            if isUnder(lower, "/r/popular") || isUnder(lower, "/r/all") {
                return .redirect(URL(string: "https://www.reddit.com/")!)
            }

        case .facebook:
            guard host.hasSuffix("facebook.com") else { return .allow }
            // Watch e il feed dei Reels non si aprono; un singolo /reel/ID sì (link ricevuto).
            if isUnder(path, "/watch") || path == "/reels" || path == "/reels/" {
                return .redirect(URL(string: "https://m.facebook.com/")!)
            }

        case .snapchat:
            guard host.hasSuffix("snapchat.com") else { return .allow }
            if isUnder(path, "/spotlight") {
                return .redirect(platform.home)
            }
        }

        return .allow
    }

    /// Cosa è stato bloccato, per l'avviso a schermo (stesse parole degli script).
    static func label(forRedirectOf url: URL, on platform: Platform) -> String {
        let path = url.path.lowercased()
        switch platform {
        case .instagram:
            if instagramReelID(url.path) != nil { return "ReelPost" }
            return path.hasPrefix("/reel") ? "Reel" : "Esplora"
        case .youtube: return "Short"
        case .x: return "Tendenze"
        case .reddit: return "Popolari"
        case .facebook: return path.hasPrefix("/watch") ? "Video" : "Reels"
        case .snapchat: return "Spotlight"
        }
    }

    /// L'ID di un reel singolo (/reel/ID, /reels/ID, /<utente>/reel/ID), oppure nil
    /// (feed dei Reels, pagine audio, sotto-pagine). Stessa regola di Scripts/instagram.js.
    static func instagramReelID(_ path: String) -> String? {
        var parts = path.split(separator: "/").map(String.init)
        if parts.count == 3 { parts.removeFirst() }   // /<utente>/reel/ID
        guard parts.count == 2, parts[0] == "reel" || parts[0] == "reels" else { return nil }
        let id = parts[1]
        guard id != "audio", id.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "_" || $0 == "-" }) else { return nil }
        return id
    }

    /// `path` è `prefix` oppure una sua sotto-pagina (`/r/all` sì, `/r/allergies` no).
    private static func isUnder(_ path: String, _ prefix: String) -> Bool {
        path == prefix || path.hasPrefix(prefix + "/")
    }
}
