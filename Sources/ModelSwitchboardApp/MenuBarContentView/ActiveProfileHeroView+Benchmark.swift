import SwiftUI
import ModelSwitchboardCore

extension ActiveProfileHeroView {
    var canBenchmark: Bool {
        store.benchmarkAvailability(for: profile) == .available
    }

    var benchmarkHelp: String {
        switch context {
        case .local:
            return "Run a quick benchmark on This Mac."
        case .remote(let name):
            return remoteBenchmarkHelp(gatewayName: name)
        }
    }

    var showsURLSelection: Bool {
        switch context {
        case .local:
            return true
        case .remote:
            return reachableEndpointURL != nil
        }
    }

    func remoteBenchmarkHelp(gatewayName: String) -> String {
        switch store.benchmarkAvailability(for: profile) {
        case .notReady: return "Benchmark disabled: model on :\(profile.port) is not ready yet."
        case .running: return "Benchmark already running on \(gatewayName)."
        case .coolingDown: return "Benchmark cooling down on \(gatewayName)."
        case .available: return "Run a quick benchmark on \(gatewayName) via the remote agent."
        }
    }
}
