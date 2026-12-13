import SwiftUI
import ModelSwitchboardCore

extension SettingsAppearanceSection {
    func filterChipToggle(
        chip: DashboardFilterChip,
        selected: Bool,
        locked: Bool,
        blockAdd: Bool,
        detail: String? = nil
    ) -> some View {
        let cannotAdd = !locked && !selected && blockAdd
        return Button {
            guard !locked, !cannotAdd else { return }
            toggleFilterChip(chip)
        } label: {
            filterChipLabel(
                chip: chip,
                selected: selected,
                cannotAdd: cannotAdd,
                detail: detail
            )
        }
        .buttonStyle(QuietCraftPressStyle())
        .disabled(locked || cannotAdd)
        .accessibilityLabel("\(chip.label) filter")
        .accessibilityHint(cannotAdd ? "Remove another filter first" : "")
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    /// Runtime row: the toggle plus an inline rename for the chip's name.
    @ViewBuilder
    func runtimeFilterRow(_ row: FilterPickerRow, selected: Bool, locked: Bool, blockAdd: Bool) -> some View {
        if renamingChipID == row.id {
            HStack(spacing: 8) {
                Image(systemName: "pencil.circle.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(accent)
                TextField("Name", text: $renameDraft)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5))
                    .foregroundStyle(theme.label)
                    .onSubmit { commitRename() }
                    .onExitCommand { renamingChipID = nil }
                Button("Done") { commitRename() }
                    .buttonStyle(QuietCraftPressStyle())
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(accent)
            }
            .padding(.vertical, 1)
        } else {
            HStack(spacing: 6) {
                filterChipToggle(
                    chip: row.chip,
                    selected: selected,
                    locked: locked,
                    blockAdd: blockAdd,
                    detail: row.detail
                )
                Button {
                    beginRenaming(row.chip)
                } label: {
                    Image(systemName: "pencil")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(theme.faint)
                        .frame(width: 18, height: 18)
                        .contentShape(Rectangle())
                }
                .buttonStyle(QuietCraftPressStyle())
                .help("Rename this filter. Leave empty to use the detected name.")
                .accessibilityLabel("Rename \(row.chip.label) filter")
            }
        }
    }
}
