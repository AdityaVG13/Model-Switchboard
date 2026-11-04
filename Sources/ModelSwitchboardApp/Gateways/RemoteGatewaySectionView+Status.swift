import SwiftUI

extension RemoteGatewaySectionView {
    @ViewBuilder
    var forceUpdateStatus: some View {
        if runtime.forceUpdatePhase != .idle {
            GatewayForceUpdateStatus(phase: runtime.forceUpdatePhase, theme: theme)
                .padding(.leading, 12)
        }
    }

    var statusColor: Color {
        if runtime.tunnelState.isFailed { return DashboardTheme.stopRed }
        if runtime.tunnelState == .connecting { return DashboardTheme.pendingOrange }
        if store.lastError != nil { return DashboardTheme.stopRed }
        if store.displayedReadyProfiles > 0 { return DashboardTheme.runningGreen }
        // Fresh contact with the agent counts as online even with 0 models ready.
        if store.lastUpdated != nil, store.statusFreshness(relativeTo: .now) == .fresh {
            return DashboardTheme.runningGreen.opacity(0.55)
        }
        return theme.dotOff
    }

    var connectionIssue: String? {
        runtime.tunnelState.failureMessage ?? store.lastError
    }
}
