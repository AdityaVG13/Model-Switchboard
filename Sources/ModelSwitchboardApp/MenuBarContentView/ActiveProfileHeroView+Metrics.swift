import SwiftUI
import ModelSwitchboardCore

extension ActiveProfileHeroView {
    @ViewBuilder
    var localTrailingMetrics: some View {
        let benchmark = store.benchmarkResult(for: profile.profile)
        if let tok = benchmark?.decodeTokensPerSec {
            tokPerSecondTile(tok)
        }
        if let elapsedMS = benchmark?.totalMS {
            responseTimeTile(elapsedMS)
        }
    }

    @ViewBuilder
    var remoteTrailingMetrics: some View {
        if let pct = HostMetricsPresentation.hostVRAMPercent(hostMetrics) {
            vramPercentTile(pct)
        }
        if let bench = compactRemoteBenchLabel {
            Text(bench)
                .font(.system(size: 10).monospacedDigit())
                .foregroundStyle(theme.sub)
                .accessibilityLabel("Benchmark \(bench)")
        }
    }

    var compactRemoteBenchLabel: String? {
        guard let parts = store.benchmarkResult(for: profile.profile)?.compactMetricLabels,
              !parts.isEmpty else { return nil }
        return parts.joined(separator: " · ")
    }
}
