import ActivityKit
import Foundation

/// Dati della Live Activity della Modalità post. Condiviso tra l'app e l'estensione widget.
struct PostModeAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Quando le app originali tornano bloccate.
        var endsAt: Date
    }

    /// Inizio della Modalità post (serve alla barra di avanzamento).
    var startedAt: Date
}
