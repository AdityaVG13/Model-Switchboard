import Foundation
import ModelSwitchboardCore

extension SwitchboardStore {
    var benchmarkCooldownRemaining: TimeInterval {
        guard let lastBenchmarkStartedAt else { return 0 }
        return max(0, Constants.benchmarkCooldownSeconds - Date().timeIntervalSince(lastBenchmarkStartedAt))
    }

    var benchmarkCooldownEndsAt: Date? {
        lastBenchmarkStartedAt?.addingTimeInterval(Constants.benchmarkCooldownSeconds)
    }

    enum BenchmarkAvailability {
        case available, notReady, running, coolingDown
    }

    func benchmarkAvailability(for profile: ModelProfileStatus? = nil) -> BenchmarkAvailability {
        if let profile, !profile.ready { return .notReady }
        if isBenchmarkInFlight { return .running }
        if benchmarkCooldownRemaining > 0 { return .coolingDown }
        return .available
    }

    func benchmarkResult(for profile: String) -> BenchmarkLatestRow? {
        benchmark?.latest?.rows.lazy.filter { $0.profile == profile }
            .max(by: { ($0.decodeTokensPerSec ?? -1) < ($1.decodeTokensPerSec ?? -1) })
    }

    var benchmarkCooldownLabel: String? {
        DurationFormatting.compactCountdown(remaining: benchmarkCooldownRemaining)
    }

    func markBenchmarkStarted() {
        let now = Date()
        lastBenchmarkStartedAt = now
        UserDefaults.standard.set(now.timeIntervalSince1970, forKey: benchmarkCooldownDefaultsKey)
    }
}
