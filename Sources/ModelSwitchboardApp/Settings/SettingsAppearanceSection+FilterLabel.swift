import SwiftUI
import ModelSwitchboardCore

extension SettingsAppearanceSection {
    func filterChipLabel(
        chip: DashboardFilterChip,
        selected: Bool,
        cannotAdd: Bool,
        detail: String?
    ) -> some View {
        HStack(spacing: 8) {
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 14))
                .foregroundStyle(selected ? accent : theme.faint)
            Text(chip.label)
                .font(.system(size: 12.5))
                .foregroundStyle(theme.label)
            Spacer(minLength: 0)
            filterChipAccessory(chip: chip, cannotAdd: cannotAdd, detail: detail)
        }
        .contentShape(Rectangle())
        .opacity(cannotAdd ? 0.55 : 1)
    }
}
