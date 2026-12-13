import SwiftUI
import ModelSwitchboardCore

extension ProfileListRowView {
    var canBenchmark: Bool {
        store.benchmarkAvailability(for: profile) == .available
    }

    var benchmarkLabel: String {
        if let gatewayDisplayName {
            return "Benchmark on \(gatewayDisplayName)"
        }
        return "Benchmark"
    }

    var benchmarkUnavailableLabel: String {
        switch store.benchmarkAvailability(for: profile) {
        case .notReady: return "Benchmark disabled · model not ready on :\(profile.port)"
        case .running: return "Benchmark running\(gatewayDisplayName.map { " on \($0)" } ?? "")…"
        case .coolingDown: return "Benchmark cooling down"
        case .available: return "Benchmark unavailable"
        }
    }
}
