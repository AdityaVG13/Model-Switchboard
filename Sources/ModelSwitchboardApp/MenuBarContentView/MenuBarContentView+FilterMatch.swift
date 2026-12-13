import SwiftUI
import ModelSwitchboardCore

extension MenuBarContentView {
    func matchesFilter(_ status: ModelProfileStatus) -> Bool {
        matchesFilter(status, in: store)
    }

    func isLocalHero(_ status: ModelProfileStatus) -> Bool {
        matchesFilter(status) && (isDisplayedRunning(status) || store.isBusy(profile: status.profile))
    }

    func isDisplayedRunning(_ status: ModelProfileStatus, relativeTo now: Date = .now) -> Bool {
        Self.isDisplayedRunning(status, in: store, relativeTo: now)
    }

    func matchesFilter(_ status: ModelProfileStatus, in store: SwitchboardStore) -> Bool {
        DashboardFilterPreferences.matches(
            status,
            filterID: profileFilter,
            isDisplayedRunning: MenuBarContentView.isDisplayedRunning(status, in: store),
            isBusy: store.isBusy(profile: status.profile),
            aliases: filterAliases
        )
    }

    /// Runners merged under one chip name in Settings, across every gateway.
    var filterAliases: [String: String] {
        DashboardFilterPreferences.runtimeAliases(
            hub.allStores.flatMap(\.sortedStatuses),
            labelOverrides: DashboardFilterPreferences.decodeLabelOverrides(filterChipLabelsRaw)
        )
    }
}
