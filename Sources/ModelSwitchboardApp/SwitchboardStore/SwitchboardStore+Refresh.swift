import Foundation
import ModelSwitchboardCore

extension SwitchboardStore {
    func canAutomaticallyRefresh(at now: ContinuousClock.Instant = .now) -> Bool {
        !isRefreshing && (remoteRefreshRetry?.notBefore ?? now) <= now
    }

    func refresh(includeDoctor: Bool = false) async {
        if refreshState.isInFlight {
            needsRefreshAgain = true
            return
        }
        needsRefreshAgain = false
        let previousState = refreshState
        refreshState = previousState.beginningRefresh()
        defer {
            if refreshState.isInFlight {
                refreshState = previousState
            }
            if needsRefreshAgain {
                needsRefreshAgain = false
                if canAutomaticallyRefresh() {
                    Task { await self.refresh(includeDoctor: includeDoctor) }
                }
            }
        }
        do {
            try await applySuccessfulRefresh(includeDoctor: includeDoctor)
            remoteRefreshRetry = nil
        } catch {
            if !gateway.isLocal, !isBenignCancellation(error) {
                let delay = remoteRefreshRetry.map { min($0.delay * 2, .seconds(60)) }
                    ?? .seconds(AutoRefreshPolicy.recoveringInterval)
                remoteRefreshRetry = (delay, .now + delay)
            }
            applyFailedRefresh(error, previousState: previousState)
        }
    }
}
