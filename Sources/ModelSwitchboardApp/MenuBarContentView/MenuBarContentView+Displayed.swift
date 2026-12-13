import Foundation
import ModelSwitchboardCore

extension MenuBarContentView {
    static func isDisplayedRunning(
        _ status: ModelProfileStatus,
        in store: SwitchboardStore,
        relativeTo now: Date = .now
    ) -> Bool {
        guard status.isBoardVisible else { return false }
        return store.profileBadgeState(for: status, relativeTo: now) == .running
    }
}
