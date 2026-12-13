import Foundation
import ModelSwitchboardCore

struct GatewayBenchmarkSection: Identifiable, Equatable {
    let id: String
    let name: String
    let benchmark: BenchmarkStatus?
    let activeBenchmarkProfiles: [String]
    let cooldownEndsAt: Date?
    var names = BenchmarkRowNames()
}

/// Dashboard names for benchmark rows. Results files record the profile id
/// and the raw runtime id ("tensorfold-qwen35-9b", "command"); the panel shows
/// the display name and runtime label the board uses for that profile. Rows
/// for profiles no longer on the board keep their raw ids.
struct BenchmarkRowNames: Equatable {
    var displayNames: [String: String] = [:]
    var runtimeLabels: [String: String] = [:]

    init() {}

    init(statuses: [ModelProfileStatus]) {
        for status in statuses {
            displayNames[status.profile] = status.displayName
            runtimeLabels[status.profile] = status.runtimeLabel?.nonEmptyTrimmed ?? status.runtime
        }
    }

    func name(_ row: BenchmarkLatestRow?) -> String {
        row?.profile.flatMap { displayNames[$0] } ?? BenchmarkMetricFormatting.benchmarkName(row)
    }

    func runtime(_ row: BenchmarkLatestRow?) -> String? {
        row?.profile.flatMap { runtimeLabels[$0] } ?? row?.runtime
    }
}
