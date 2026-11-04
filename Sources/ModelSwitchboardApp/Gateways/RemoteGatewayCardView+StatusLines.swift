import SwiftUI
import ModelSwitchboardCore

extension RemoteGatewayCardView {
    @ViewBuilder
    func statusLines(agentStale: Bool, metrics: HostMetricsPayload?) -> some View {
        if runtime.forceUpdatePhase != .idle {
            GatewayForceUpdateStatus(phase: runtime.forceUpdatePhase, theme: theme)
        } else if agentStale, !entry.unsupported {
            Text(GatewayConnectionBadge.help(
                for: runtime,
                agentStale: true,
                remoteVersion: metrics?.agentVersion
            ))
            .font(.system(size: 10.5))
            .foregroundStyle(DashboardTheme.pendingOrange)
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}
