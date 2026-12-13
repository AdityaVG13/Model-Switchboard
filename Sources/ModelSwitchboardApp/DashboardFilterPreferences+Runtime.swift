import Foundation
import ModelSwitchboardCore

extension DashboardFilterPreferences {
    /// Resolves stored ids to chips, labelling runtimes from the live board.
    /// A pinned runtime with no profiles left keeps its raw id as label.
    static func chips(
        fromIDs ids: [String],
        statuses: [ModelProfileStatus],
        labelOverrides: [String: String] = [:]
    ) -> [DashboardFilterChip] {
        var labels = labelOverrides
        for runtime in runtimesInUse(statuses, labelOverrides: labelOverrides) {
            labels[runtime.chip.id] = runtime.chip.label
        }
        // A pinned runner that now belongs to a merged chip resolves to that
        // chip; the merged chip appears once.
        let aliases = runtimeAliases(statuses, labelOverrides: labelOverrides)
        var seen = Set<String>()
        return ids.compactMap { raw in
            let id = aliases[raw] ?? raw
            guard seen.insert(id).inserted else { return nil }
            return chip(fromID: id, labels: labels)
        }
    }

    static func chip(fromID id: String, labels: [String: String]) -> DashboardFilterChip? {
        if id == DashboardFilterChip.all.id { return .all }
        if id == DashboardFilterChip.running.id { return .running }
        guard id.hasPrefix("runtime:") else { return nil }
        let needle = String(id.dropFirst("runtime:".count))
        guard !needle.isEmpty else { return nil }
        return DashboardFilterChip(id: id, label: labels[id] ?? needle)
    }
}
