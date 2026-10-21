import DeviceActivity
import Foundation

/// Gira in background, svegliata dal sistema: rimette lo scudo a fine Modalità post
/// anche se Lume è chiusa.
final class LumeMonitor: DeviceActivityMonitor {
    override func intervalWillEndWarning(for activity: DeviceActivityName) {
        super.intervalWillEndWarning(for: activity)
        if activity == .postMode { relock() }
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        if activity == .postMode { relock() }
    }

    private func relock() {
        Shield.postModeUntil = nil
        Shield.reconcile()
    }
}
