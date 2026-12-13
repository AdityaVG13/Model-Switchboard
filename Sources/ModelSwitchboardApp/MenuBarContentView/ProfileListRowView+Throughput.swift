import SwiftUI
import ModelSwitchboardCore

extension ProfileListRowView {
    func appendThroughputParts(to parts: inout [String]) {
        if let serving = HostMetricsPresentation.servingRateLabel(profile) {
            parts.append(serving)
            return
        }
        if let result = store.benchmarkResult(for: profile.profile) {
            parts.append(contentsOf: result.compactMetricLabels)
        }
    }
}
