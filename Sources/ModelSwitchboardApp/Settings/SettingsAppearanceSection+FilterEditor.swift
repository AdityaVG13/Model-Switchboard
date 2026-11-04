import SwiftUI
import ModelSwitchboardCore

extension SettingsAppearanceSection {
    var filterChipsEditor: some View {
        let selected = selectedFilterChipIDs
        let automatic = filtersAreAutomatic
        let atCap = selected.count >= DashboardFilterPreferences.maxChips
        let runtimes = runtimeFilterRows
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Dashboard filters")
                    .font(.system(size: 12.5))
                    .foregroundStyle(theme.label)
                Spacer()
                SettingsSegmentedControl(
                    options: ["auto", "custom"],
                    label: { $0 == "auto" ? "Automatic" : "Custom" },
                    selection: filterModeBinding,
                    theme: theme
                )
            }
            Text(filterModeFootnote(automatic: automatic, selectedCount: selected.count))
                .font(.system(size: 10.5))
                .foregroundStyle(theme.sub)
                .fixedSize(horizontal: false, vertical: true)

            filterPickerHeading("STATUS")
            filterChipToggle(chip: .all, selected: true, locked: true, blockAdd: false)
            filterChipToggle(
                chip: .running,
                selected: selected.contains(DashboardFilterChip.running.id),
                locked: automatic,
                blockAdd: atCap
            )

            filterPickerHeading("RUNTIMES IN USE")
            if runtimes.isEmpty {
                Text("No profiles yet. Runtimes appear here as soon as a profile uses one.")
                    .font(.system(size: 10.5))
                    .foregroundStyle(theme.faint)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(runtimes) { row in
                runtimeFilterRow(
                    row,
                    selected: selected.contains(row.chip.id),
                    locked: automatic,
                    blockAdd: atCap
                )
            }
        }
        .padding(SettingsChrome.rowInsets)
    }

    func filterModeFootnote(automatic: Bool, selectedCount: Int) -> String {
        let cap = DashboardFilterPreferences.maxChips
        if automatic {
            return "The strip shows All, Running, and each runtime your profiles use on this Mac and your gateways, most-used first (up to \(cap))."
        }
        return "Pick up to \(cap) chips for the strip (\(selectedCount)/\(cap)). All stays pinned."
    }

    func filterPickerHeading(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9.5, weight: .semibold))
            .tracking(0.6)
            .foregroundStyle(theme.faint)
            .padding(.top, 4)
    }
}
