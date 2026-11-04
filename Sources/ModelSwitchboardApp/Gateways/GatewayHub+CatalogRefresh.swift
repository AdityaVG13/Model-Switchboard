import Foundation
import ModelSwitchboardCore

extension GatewayHub {
    func stopEverything() async {
        // Unstructured MainActor-inheriting tasks: stores run their stop-alls
        // concurrently while each store mutation stays on the main actor.
        let tasks = allStores.map { store in
            Task { await store.stopAll() }
        }
        for task in tasks {
            await task.value
        }
    }

    func refreshAll() {
        let now = Date()
        // Manual refresh is already coalesced per-store via `isRefreshing`, but
        // the header used to swap controls on every press; still debounce the
        // kick so we do not stack remote status storms (~1s each).
        if let lastManualRefreshAt, now.timeIntervalSince(lastManualRefreshAt) < 0.75 {
            return
        }
        lastManualRefreshAt = now
        for store in allStores {
            Task { await store.refresh(includeDoctor: true) }
        }
    }

    /// Board age past which opening the dashboard re-fetches status. Shorter
    /// than every auto-refresh cadence except pending/recovering, so spam
    /// open/close costs at most one status call per store per window.
    static let openRefreshMaxAgeSeconds: TimeInterval = 5

    /// Dashboard-open refresh. Idle auto-refresh runs every 10 minutes
    /// (`AutoRefreshPolicy.idleInterval`), so without this the board can open
    /// showing state that old. Status only -- doctor stays on its own cadence.
    func refreshStaleStoresOnOpen(now: Date = Date()) {
        for store in storesNeedingOpenRefresh(now: now) {
            Task { await store.refresh() }
        }
    }

    /// Stores whose last success is older than the open window, skipping
    /// in-flight refreshes and SSH gateways whose tunnel is not up (their
    /// tunnel callbacks drive refresh once it establishes).
    func storesNeedingOpenRefresh(now: Date) -> [SwitchboardStore] {
        let reachableRemotes = enabledRemoteRuntimes
            .filter { $0.config.kind != .ssh || $0.tunnelState.isEstablished }
            .map(\.store)
        return ([localStore] + reachableRemotes).filter { store in
            guard !store.isRefreshing else { return false }
            guard let lastUpdated = store.lastUpdated else { return true }
            return now.timeIntervalSince(lastUpdated) > Self.openRefreshMaxAgeSeconds
        }
    }
}
