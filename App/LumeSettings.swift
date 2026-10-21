import Foundation
import SwiftUI
import WidgetKit

extension Notification.Name {
    /// Inviata quando cambia un'opzione dei filtri: le web view ricaricano gli script.
    /// `userInfo["platform"]` (rawValue) limita la ricarica a un social; senza, ricaricano tutte.
    static let lumeSettingsChanged = Notification.Name("lumeSettingsChanged")
}

/// Preferenze generali dell'app: chi sei e quali social usi.
/// Tutto resta sul telefono (UserDefaults), niente account e niente server.
@MainActor
final class AppPrefs: ObservableObject {
    static let shared = AppPrefs()

    private enum Key {
        static let userName = "lume.userName"
        static let hasOnboarded = "lume.hasOnboarded"
        static let hasEverOnboarded = "lume.hasEverOnboarded"
        static let enabled = "lume.enabledPlatforms"
    }

    private let defaults = UserDefaults.standard

    @Published var userName: String {
        didSet { defaults.set(userName, forKey: Key.userName) }
    }

    @Published var hasOnboarded: Bool {
        didSet {
            defaults.set(hasOnboarded, forKey: Key.hasOnboarded)
            if hasOnboarded { defaults.set(true, forKey: Key.hasEverOnboarded) }
        }
    }

    /// true dopo il primo onboarding completo: "Rivedi l'introduzione" parte dalle scelte attuali.
    var hasEverOnboarded: Bool { defaults.bool(forKey: Key.hasEverOnboarded) }

    /// Social attivi, nell'ordine in cui compaiono (carosello della Home, widget).
    @Published private(set) var enabledPlatforms: [Platform] {
        didSet {
            defaults.set(enabledPlatforms.map(\.rawValue), forKey: Key.enabled)
            SharedPrefs.enabledPlatforms = enabledPlatforms.map(\.rawValue)
            // Il widget mostra i social attivi: va ridisegnato.
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    private init() {
        userName = defaults.string(forKey: Key.userName) ?? ""
        hasOnboarded = defaults.bool(forKey: Key.hasOnboarded)
        enabledPlatforms = Self.platforms(defaults.stringArray(forKey: Key.enabled)) ?? [.instagram, .youtube, .x]
        SharedPrefs.enabledPlatforms = enabledPlatforms.map(\.rawValue)
    }

    private static func platforms(_ raw: [String]?) -> [Platform]? {
        raw?.compactMap(Platform.init(rawValue:))
    }

    func isEnabled(_ platform: Platform) -> Bool { enabledPlatforms.contains(platform) }

    /// Attiva o disattiva un social.
    func setEnabled(_ platform: Platform, _ on: Bool) {
        if on {
            guard !isEnabled(platform) else { return }
            enabledPlatforms = Platform.allCases.filter { $0 == platform || isEnabled($0) }
        } else {
            enabledPlatforms.removeAll { $0 == platform }
        }
    }

    /// Imposta i social attivi tutti insieme (onboarding), nell'ordine scelto.
    func configure(enabled: [Platform]) {
        var seen = Set<Platform>()
        enabledPlatforms = enabled.filter { seen.insert($0).inserted }
    }
}

/// Opzioni dei filtri, lette dagli script come `window.__LUME__`.
enum LumeSettings {
    static let igHideFeedKey = "igHideFeed"
    static let ytHideHomeKey = "ytHideHome"
    static let ytBackgroundAudioKey = "ytBackgroundAudio"
    static let xFollowingOnlyKey = "xFollowingOnly"
    static let redditHidePopularKey = "redditHidePopular"
    static let fbHideFeedKey = "fbHideFeed"

    static func bool(_ key: String, default value: Bool) -> Bool {
        UserDefaults.standard.object(forKey: key) as? Bool ?? value
    }

    static var youtubeBackgroundAudio: Bool { bool(ytBackgroundAudioKey, default: true) }

    /// Le opzioni che valgono anche per i caricamenti completi (App/Rules.swift).
    static var ruleOptions: RuleOptions {
        RuleOptions(redditHidePopular: bool(redditHidePopularKey, default: true))
    }

    static func notifyChanged(_ platform: Platform? = nil) {
        NotificationCenter.default.post(name: .lumeSettingsChanged, object: nil,
                                        userInfo: platform.map { ["platform": $0.rawValue] })
    }

    static func config(for platform: Platform) -> [String: Any] {
        var config: [String: Any] = ["platform": platform.rawValue]
        switch platform {
        case .instagram:
            config["hideFeed"] = bool(igHideFeedKey, default: false)
        case .youtube:
            config["hideHomeFeed"] = bool(ytHideHomeKey, default: true)
            config["backgroundAudio"] = youtubeBackgroundAudio
        case .x:
            config["followingOnly"] = bool(xFollowingOnlyKey, default: true)
        case .reddit:
            config["hidePopular"] = bool(redditHidePopularKey, default: true)
        case .facebook:
            config["hideFeed"] = bool(fbHideFeedKey, default: false)
        case .snapchat:
            break
        }
        return config
    }
}

/// Monta lo script da iniettare: configurazione + utilità comuni + regole della piattaforma.
enum ScriptBuilder {
    static func source(for platform: Platform) -> String {
        let config = LumeSettings.config(for: platform)
        let json = (try? JSONSerialization.data(withJSONObject: config))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return """
        window.__LUME__ = \(json);
        \(load("common"))
        \(load(platform.scriptName))
        """
    }

    private static func load(_ name: String) -> String {
        guard let url = Bundle.main.url(forResource: name, withExtension: "js"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            assertionFailure("Script \(name).js mancante nel bundle")
            return ""
        }
        return text
    }
}
