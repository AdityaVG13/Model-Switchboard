import SwiftUI
import ModelSwitchboardCore

extension SettingsAppearanceSection {
    @ViewBuilder
    func filterChipAccessory(chip: DashboardFilterChip, cannotAdd: Bool, detail: String?) -> some View {
        if chip == .all {
            Text("Required")
                .font(.system(size: 10))
                .foregroundStyle(theme.faint)
        } else if cannotAdd {
            Text("Max \(DashboardFilterPreferences.maxChips)")
                .font(.system(size: 10))
                .foregroundStyle(theme.faint)
        } else if let detail {
            Text(detail)
                .font(.system(size: 10).monospacedDigit())
                .foregroundStyle(theme.faint)
        }
    }
}
