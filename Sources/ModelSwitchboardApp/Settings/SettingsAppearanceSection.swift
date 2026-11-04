import SwiftUI
import ModelSwitchboardCore

struct SettingsAppearanceSection: View {
    var hub: GatewayHub?
    let theme: DashboardTheme
    let accent: Color

    @AppStorage(DashboardAppearanceKeys.theme)
    var themePreferenceRaw: String = DashboardThemePreference.system.rawValue

    @AppStorage(DashboardAppearanceKeys.accent)
    var accentRaw: String = DashboardAccent.orange.rawValue

    @AppStorage(DashboardAppearanceKeys.menuBarShowsReadyCount)
    var menuBarShowsReadyCount = true

    @AppStorage(DashboardAppearanceKeys.filterChips)
    var filterChipsRaw: String = DashboardFilterPreferences.automaticRaw

    @AppStorage(DashboardAppearanceKeys.filterChipLabels)
    var filterChipLabelsRaw: String = "{}"

    /// Chip whose name is being edited inline in the picker.
    @State var renamingChipID: String?
    @State var renameDraft: String = ""

    var body: some View {
        SettingsGroup(title: "APPEARANCE", theme: theme) {
            themeRow
            SettingsDivider(theme: theme)
            accentRow
            SettingsDivider(theme: theme)
            menuBarShowsRow
            SettingsDivider(theme: theme)
            filterChipsEditor
        }
    }
}
