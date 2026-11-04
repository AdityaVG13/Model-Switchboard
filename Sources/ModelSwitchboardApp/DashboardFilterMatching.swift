import Foundation
import ModelSwitchboardCore

extension DashboardFilterPreferences {
    static func matches(
        _ status: ModelProfileStatus,
        filterID: String,
        isDisplayedRunning: Bool,
        isBusy: Bool,
        aliases: [String: String] = [:]
    ) -> Bool {
        if filterID == DashboardFilterChip.all.id {
            return true
        }
        if filterID == DashboardFilterChip.running.id {
            return isDisplayedRunning || isBusy
        }
        // Exact runner identity: a chip matches precisely the profiles it
        // counts in Settings. Unknown / stale ids match nothing rather than
        // silently matching everything.
        // `aliases` maps runners the user merged under one name to that chip.
        let runner = DashboardFilterChip.runtimeID(for: status)
        return filterID == (aliases[runner] ?? runner)
    }
}
