import Foundation
import ManagedSettings

/// Abbinamento tra le app scelte in Screen Time e i social di Lume ("Collega le tue app").
/// Screen Time dà solo token opachi: senza abbinamento la schermata di blocco non sa quale social aprire.
///
/// Solo Foundation + ManagedSettings: il file entra nell'app, in LumeMonitor e nelle due estensioni
/// dello scudo (che non vedono `Platform`, quindi qui i social sono i loro rawValue).
enum AppPairing {
    private static let pairingKey = "lume.pairing"
    /// I social che Lume sa aprire (rawValue di `Platform`).
    static let knownPlatformIDs: Set<String> = ["instagram", "youtube", "x", "reddit", "facebook", "snapchat"]

    // MARK: - Abbinamento scelto dall'utente

    /// Il social abbinato a un'app (rawValue di `Platform`), oppure nil.
    static func platformID(for token: ApplicationToken) -> String? {
        guard let key = key(for: token) else { return nil }
        return load(pairingKey)[key]
    }

    /// Abbina (o, con nil, disabbina) un'app a un social.
    static func set(_ platformID: String?, for token: ApplicationToken) {
        guard let key = key(for: token) else { return }
        var map = load(pairingKey)
        if let platformID, knownPlatformIDs.contains(platformID) {
            map[key] = platformID
        } else {
            map[key] = nil
        }
        save(map, pairingKey)
    }

    /// Quante app scelte in Screen Time sono abbinate a un social.
    static func pairedCount(in tokens: Set<ApplicationToken>) -> Int {
        tokens.filter { platformID(for: $0) != nil }.count
    }

    // MARK: - Social indovinato

    /// Riconosce le app ufficiali dei social dal bundle id o dal nome. Serve solo al nome sulla schermata
    /// generica: i pulsanti ricevono solo il token, quindi senza abbinamento aprono Lume e non un social.
    static func guess(bundleIdentifier: String?, name: String?) -> String? {
        if let bundle = bundleIdentifier?.lowercased() {
            let bundles: [String: String] = [
                "com.burbn.instagram": "instagram",
                "com.google.ios.youtube": "youtube",
                "com.atebits.tweetie2": "x",
                "com.reddit.reddit": "reddit",
                "com.facebook.facebook": "facebook",
                "com.toyopagroup.picaboo": "snapchat",
            ]
            if let id = bundles[bundle] { return id }
        }
        if let name = name?.trimmingCharacters(in: .whitespaces).lowercased(), !name.isEmpty {
            let names: [String: String] = [
                "instagram": "instagram",
                "youtube": "youtube",
                "x": "x",
                "twitter": "x",
                "reddit": "reddit",
                "facebook": "facebook",
                "snapchat": "snapchat",
            ]
            if let id = names[name] { return id }
        }
        return nil
    }

    // MARK: - Archivio

    /// Chiave stabile del token: JSON codificato in base64.
    private static func key(for token: ApplicationToken) -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return (try? encoder.encode(token))?.base64EncodedString()
    }

    private static func load(_ key: String) -> [String: String] {
        AppGroup.defaults.dictionary(forKey: key) as? [String: String] ?? [:]
    }

    private static func save(_ map: [String: String], _ key: String) {
        AppGroup.defaults.set(map, forKey: key)
    }
}
