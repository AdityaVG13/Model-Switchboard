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
        if let lastManualRefreshAt, now.timeIntervalSince(lastManualRefreshAt) < 0.75 {
            return
        }
        lastManualRefreshAt = now
        for store in storesAvailableForManualRefresh {
            Task { await store.refresh(includeDoctor: true) }
        }
    }

    private var storesWithTransport: [SwitchboardStore] {
        [localStore] + enabledRemoteRuntimes
            .filter { $0.config.kind != .ssh || $0.tunnelState.isEstablished }
            .map(\.store)
    }

    var storesAvailableForManualRefresh: [SwitchboardStore] {
        storesWithTransport.filter { !$0.isRefreshing }
    }

    /// Maximum age of a healthy board before a dashboard open re-fetches it.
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
        storesWithTransport.filter { store in
            guard store.canAutomaticallyRefresh() else { return false }
            guard let lastUpdated = store.lastUpdated else { return true }
            return now.timeIntervalSince(lastUpdated) > Self.openRefreshMaxAgeSeconds
        }
    }
}
