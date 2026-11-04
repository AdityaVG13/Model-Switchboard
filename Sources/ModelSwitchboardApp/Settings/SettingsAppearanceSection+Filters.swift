import SwiftUI
import ModelSwitchboardCore

/// One runtime row in the filter picker.
struct FilterPickerRow: Identifiable {
    let chip: DashboardFilterChip
    /// "3 profiles" for runtimes in use; "Not in use" for a pinned leftover.
    let detail: String
    /// Runners this chip covers; renaming applies to all of them.
    var memberIDs: [String] = []

    var id: String { chip.id }
}

extension SettingsAppearanceSection {
    var boardStatuses: [ModelProfileStatus] {
        hub?.allStores.flatMap(\.sortedStatuses) ?? []
    }

    var filtersAreAutomatic: Bool {
        DashboardFilterPreferences.isAutomatic(raw: filterChipsRaw)
    }

    var chipLabelOverrides: [String: String] {
        DashboardFilterPreferences.decodeLabelOverrides(filterChipLabelsRaw)
    }

    /// Chip ids the dashboard strip shows right now (automatic or chosen).
    var selectedFilterChipIDs: [String] {
        if filtersAreAutomatic {
            return DashboardFilterPreferences.automaticChipIDs(statuses: boardStatuses, labelOverrides: chipLabelOverrides)
        }
        // Pinned runners that were merged resolve to the merged chip's id.
        return DashboardFilterPreferences
            .chips(fromIDs: DashboardFilterPreferences.decodeChipIDs(filterChipsRaw), statuses: boardStatuses, labelOverrides: chipLabelOverrides)
            .map(\.id)
    }

    /// Runtimes in use, then any pinned runtime whose profiles are gone so it
    /// can still be unpinned.
    var runtimeFilterRows: [FilterPickerRow] {
        let overrides = chipLabelOverrides
        let inUse = DashboardFilterPreferences.runtimesInUse(boardStatuses, labelOverrides: overrides)
        let inUseIDs = Set(inUse.map(\.chip.id))
        let rows = inUse.map { runtime in
            let profiles = runtime.profileCount == 1 ? "1 profile" : "\(runtime.profileCount) profiles"
            let runners = runtime.memberIDs.count
            return FilterPickerRow(
                chip: runtime.chip,
                detail: runners > 1 ? "\(profiles) · \(runners) runners" : profiles,
                memberIDs: runtime.memberIDs
            )
        }
        let leftovers = DashboardFilterPreferences
            .chips(fromIDs: selectedFilterChipIDs, statuses: boardStatuses, labelOverrides: overrides)
            .filter { $0.id.hasPrefix("runtime:") && !inUseIDs.contains($0.id) }
            .map { FilterPickerRow(chip: $0, detail: "Not in use") }
        return rows + leftovers
    }

    func beginRenaming(_ chip: DashboardFilterChip) {
        renameDraft = chip.label
        renamingChipID = chip.id
    }

    /// Saves the inline rename for every runner the chip covers. Giving it
    /// another chip's name merges the two; an empty name restores detected
    /// labels and splits a merged chip.
    func commitRename() {
        guard let id = renamingChipID else { return }
        filterChipLabelsRaw = DashboardFilterPreferences.renaming(
            filterChipLabelsRaw, chipID: id, to: renameDraft, statuses: boardStatuses
        )
        renamingChipID = nil
    }

    var filterModeBinding: Binding<String> {
        Binding(
            get: { filtersAreAutomatic ? "auto" : "custom" },
            set: { mode in
                if mode == "auto" {
                    filterChipsRaw = DashboardFilterPreferences.automaticRaw
                } else if filtersAreAutomatic {
                    // Start the custom list from what the strip shows now.
                    filterChipsRaw = DashboardFilterPreferences.encodeChipIDs(selectedFilterChipIDs)
                }
            }
        )
    }
}
