import Foundation

enum DashboardAppearanceKeys {
    static let theme = "dashboardTheme"
    static let accent = "dashboardAccent"
    static let menuBarShowsReadyCount = "menuBarShowsReadyCount"
    /// JSON array of dashboard filter chip ids (All/Running/runtime:…).
    static let filterChips = "dashboardFilterChips"
    /// JSON object of filter chip id -> name the user gave it in Settings.
    static let filterChipLabels = "dashboardFilterChipLabels"
}
