import SwiftUI
import ModelSwitchboardCore

extension BenchmarksPanelView {
    /// The host is already the section header, so the line names only the
    /// suite and runner.
    func suiteLine(latest: BenchmarkLatestReport, runtime: String?) -> String {
        let suite = "suite " + BenchmarkMetricFormatting.suiteLabel(latest.suite).lowercased()
        guard let runtime else { return suite }
        return suite + " · " + runtime
    }

    func gigabytes(_ megabytes: Double?) -> String {
        guard let megabytes else { return "\u{2014}" }
        return String(format: "%.1f", megabytes / 1024)
    }

    func latestRunLabel(_ generatedAt: String?) -> String {
        guard let date = Self.parsedGeneratedAt(generatedAt) else { return "LATEST RUN" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return "LATEST RUN \u{00b7} \(formatter.string(from: date).uppercased())"
    }

    static func formattedGeneratedAt(_ value: String?) -> String {
        BenchmarkTimestampFormatting.formattedGeneratedAt(value)
    }

    static func parsedGeneratedAt(_ value: String?) -> Date? {
        BenchmarkTimestampFormatting.parsedGeneratedAt(value)
    }
}
