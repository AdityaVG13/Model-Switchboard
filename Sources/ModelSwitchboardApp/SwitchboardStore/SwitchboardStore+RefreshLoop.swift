import Foundation
import ModelSwitchboardCore

extension SwitchboardStore {
    func runAutoRefreshLoop() async {
        await refresh()
        let clock = ContinuousClock()
        while !Task.isCancelled {
            let now = clock.now
            let deadline = remoteRefreshRetry.map {
                isRefreshing ? max($0.notBefore, now + .seconds(AutoRefreshPolicy.recoveringInterval)) : $0.notBefore
            } ?? now + .seconds(autoRefreshPolicy.interval)
            do {
                try await clock.sleep(until: deadline)
            } catch {
                if isBenignCancellation(error) { break }
                Self.logger.error("Auto refresh sleep failed: \(String(describing: error), privacy: .public)")
                break
            }
            if Task.isCancelled { break }
            if canAutomaticallyRefresh() { await refresh() }
        }
    }
}
