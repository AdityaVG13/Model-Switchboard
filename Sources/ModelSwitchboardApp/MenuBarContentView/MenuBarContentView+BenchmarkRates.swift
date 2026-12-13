import Foundation
import ModelSwitchboardCore

extension BenchmarkLatestRow {
    var compactMetricLabels: [String] {
        var parts: [String] = []
        if let decodeTokensPerSec {
            parts.append(String(format: "%.1f t/s", decodeTokensPerSec))
        }
        if let totalMS {
            parts.append(String(format: "%.0f ms total", totalMS))
        }
        return parts
    }
}
