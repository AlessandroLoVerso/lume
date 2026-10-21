import Foundation

/// I social che Lume apre nel proprio browser filtrato.
/// Solo Foundation: il file entra anche nei test (Tests/swift-tests.sh).
enum Platform: String, CaseIterable, Identifiable, Codable {
    case instagram
    case youtube
    case x
    case reddit
    case facebook
    case snapchat

    var id: String { rawValue }

    var title: String {
        switch self {
        case .instagram: return "Instagram"
        case .youtube: return "YouTube"
        case .x: return "X"
        case .reddit: return "Reddit"
        case .facebook: return "Facebook"
        case .snapchat: return "Snapchat"
        }
    }

    /// Cosa resta dentro Lume.
    var keeps: String {
        switch self {
        case .instagram: return "Messaggi, storie, profili e ricerca"
        case .youtube: return "Ricerca, iscrizioni e video normali"
        case .x: return "Seguiti, messaggi, profili e ricerca"
        case .reddit: return "Le tue community, post e messaggi"
        case .facebook: return "Gruppi, profili ed eventi"
        case .snapchat: return "Chat e snap degli amici"
        }
    }

    /// Cosa sparisce.
    var hides: String {
        switch self {
        case .instagram: return "Feed dei Reels, Esplora, suggeriti e sponsorizzati (i reel nel feed restano fermi)"
        case .youtube: return "Shorts e pubblicità"
        case .x: return "\"Per te\", tendenze e sponsorizzati"
        case .reddit: return "Popolari, consigliati e promossi"
        case .facebook: return "Feed dei Reels, Watch e sponsorizzati (i video nel feed restano fermi)"
        case .snapchat: return "Spotlight e Discover"
        }
    }

    /// Snapchat per web è pensato per i computer: su iPhone può non funzionare.
    var isExperimental: Bool { self == .snapchat }

    /// Pagina di partenza (versione mobile del sito, quando esiste).
    var home: URL {
        switch self {
        case .instagram: return URL(string: "https://www.instagram.com/")!
        case .youtube: return URL(string: "https://m.youtube.com/")!
        case .x: return URL(string: "https://x.com/home")!
        case .reddit: return URL(string: "https://www.reddit.com/")!
        case .facebook: return URL(string: "https://m.facebook.com/")!
        case .snapchat: return URL(string: "https://web.snapchat.com/")!
        }
    }

    /// Nome del file JS in Scripts/ con le regole della piattaforma.
    var scriptName: String { rawValue }

    /// User agent completo da usare al posto di quello di sistema, se serve.
    /// Snapchat per web accetta solo browser da computer.
    var customUserAgent: String? {
        switch self {
        case .snapchat:
            return "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
        default:
            return nil
        }
    }

    /// A quale social appartiene un link (per "Incolla un link"). Solo i domini principali,
    /// non quelli di login condivisi (google.com, facebook.com per Instagram…).
    static func from(url: URL) -> Platform? {
        guard let host = url.host?.lowercased() else { return nil }
        func matches(_ domains: [String]) -> Bool {
            domains.contains { host == $0 || host.hasSuffix("." + $0) }
        }
        if matches(["instagram.com", "instagr.am"]) { return .instagram }
        if matches(["youtube.com", "youtu.be"]) { return .youtube }
        if matches(["x.com", "twitter.com"]) { return .x }
        if matches(["reddit.com", "redd.it"]) { return .reddit }
        if matches(["facebook.com", "fb.com", "fb.watch"]) { return .facebook }
        if matches(["snapchat.com"]) { return .snapchat }
        return nil
    }

    /// Domini che restano dentro Lume. Tutto il resto si apre in Safari.
    /// Includono i domini di login (Facebook per Instagram, Google per YouTube…).
    func isInternal(host: String) -> Bool {
        let host = host.lowercased()
        let domains: [String]
        switch self {
        case .instagram:
            domains = ["instagram.com", "cdninstagram.com", "facebook.com", "facebook.net", "fbcdn.net"]
        case .youtube:
            domains = ["youtube.com", "youtu.be", "google.com", "googleapis.com", "gstatic.com",
                       "googleusercontent.com", "ggpht.com", "ytimg.com", "googlevideo.com"]
            // Google a volte passa da domini nazionali (accounts.google.it, consent.google.it…)
            if host.hasPrefix("google.") || host.contains(".google.") { return true }
        case .x:
            domains = ["x.com", "twitter.com", "twimg.com", "t.co", "x.ai",
                       "google.com", "gstatic.com", "apple.com"]
        case .reddit:
            domains = ["reddit.com", "redd.it", "redditmedia.com", "redditstatic.com", "reddituploads.com",
                       "google.com", "gstatic.com", "apple.com"]
        case .facebook:
            domains = ["facebook.com", "fb.com", "fb.me", "fbcdn.net", "facebook.net", "messenger.com"]
        case .snapchat:
            domains = ["snapchat.com", "snap.com", "sc-cdn.net", "sc-static.net", "snapkit.com"]
        }
        return domains.contains { host == $0 || host.hasSuffix("." + $0) }
    }
}
