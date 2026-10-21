import ActivityKit
import Foundation
import os

/// Conto alla rovescia della Modalità post nella Dynamic Island e sulla schermata di blocco.
/// Le firme pubbliche sono il contratto usato dal resto dell'app.
@MainActor
enum PostModeLiveActivity {
    private static let log = Logger(subsystem: "Lume", category: "LiveActivity")

    private static var running: [Activity<PostModeAttributes>] {
        Activity<PostModeAttributes>.activities.filter {
            $0.activityState == .active || $0.activityState == .stale
        }
    }

    /// Avvia (o riavvia) il conto alla rovescia fino a `end`.
    static func start(until end: Date) {
        guard end > Date() else { self.end(); return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            log.info("Live Activity disattivate dall'utente: niente conto alla rovescia")
            return
        }
        let previous = Activity<PostModeAttributes>.activities
        let content = ActivityContent(state: PostModeAttributes.ContentState(endsAt: end), staleDate: end)
        do {
            _ = try Activity.request(attributes: PostModeAttributes(startedAt: Date()), content: content)
        } catch {
            log.error("Impossibile avviare la Live Activity: \(error.localizedDescription, privacy: .public)")
            return
        }
        // Chiude le attività precedenti solo dopo aver avviato la nuova.
        endAll(previous)
    }

    /// Chiude subito tutte le attività di Lume.
    static func end() {
        endAll(Activity<PostModeAttributes>.activities)
    }

    /// Al ritorno in app: allinea l'attività allo stato reale della Modalità post.
    static func reconcile(postModeUntil: Date?) {
        guard let until = postModeUntil, until > Date() else { end(); return }
        let current = running
        guard let activity = current.first else { start(until: until); return }
        // Tiene solo la prima, chiude eventuali duplicati.
        endAll(Array(current.dropFirst()))
        if abs(activity.content.state.endsAt.timeIntervalSince(until)) > 1 {
            let content = ActivityContent(state: PostModeAttributes.ContentState(endsAt: until), staleDate: until)
            Task { await activity.update(content) }
        }
    }

    private static func endAll(_ activities: [Activity<PostModeAttributes>]) {
        guard !activities.isEmpty else { return }
        Task {
            for activity in activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
