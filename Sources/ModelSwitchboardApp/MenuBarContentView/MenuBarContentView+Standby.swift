import SwiftUI
import ModelSwitchboardCore

extension MenuBarContentView {
    @ViewBuilder
    var localStandbyBlock: some View {
        if showsLocalModelList {
            VStack(alignment: .leading, spacing: 0) {
                DashboardSectionLabel(text: localSectionTitle, theme: theme)
                .padding(EdgeInsets(top: 6, leading: 4, bottom: 4, trailing: 4))

                if standbyProfiles.isEmpty {
                    emptyCopy(localEmptyMessage, compact: true)
                } else {
                    ForEach(standbyProfiles) { profile in
                        profileRow(profile)
                    }
                }
            }
            .padding(EdgeInsets(top: 0, leading: 10, bottom: 6, trailing: 10))
        } else if profileFilter != DashboardFilterChip.all.id, !boardHasAnyFilterMatch {
            filterMissMessage
        }
    }

    /// With gateways on the board, This Mac's list is titled like each
    /// gateway section ("SPARK · 0∕4 READY") so the sections read as peers.
    var localSectionTitle: String {
        if hub.hasRemoteGateways {
            return "THIS MAC · \(store.displayedReadyProfiles)\u{2215}\(store.summary.totalProfiles) READY"
        }
        return heroProfile != nil ? "STANDBY · \(standbyProfiles.count)" : "MODELS · \(standbyProfiles.count)"
    }

    func profileRow(_ profile: ModelProfileStatus) -> some View {
        ProfileListRowView(
            profile: profile,
            store: store,
            showReachability: false,
            onOpenBenchmarks: { setInspectorPanel(.benchmarks) },
            theme: theme,
            accent: accent
        )
    }
}
