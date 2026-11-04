import Foundation
import Darwin

@MainActor
final class SystemMetricsMonitor: ObservableObject {
    @Published var cpuUsagePercent: Double?
    @Published var memoryUsagePercent: Double?
    @Published var gpuUsagePercent: Double?
    @Published var cpuHistory: [Double] = []
    @Published var memoryHistory: [Double] = []
    @Published var gpuHistory: [Double] = []

    static let historyLimit = 16

    struct CPUSample {
        let totalTicks: UInt64
        let idleTicks: UInt64
    }

    typealias MetricsDictionary = [String: AnyObject]

    private var timer: Timer?
    private var cpuPrimeTask: Task<Void, Never>?
    var previousCPUSample: CPUSample?

    /// CPU% is a tick delta, so the first sample after `start` only primes it.
    /// Without a quick follow-up the CPU tile reads `--` for a full interval
    /// every time the menu opens.
    static let cpuPrimeDelay: Duration = .milliseconds(750)

    func start(interval: TimeInterval = 5) {
        guard timer == nil else { return }
        sample()
        if cpuUsagePercent == nil {
            scheduleCPUPrimeFollowUp()
        }

        let nextTimer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.sample()
            }
        }
        RunLoop.main.add(nextTimer, forMode: .common)
        timer = nextTimer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        cpuPrimeTask?.cancel()
        cpuPrimeTask = nil
        previousCPUSample = nil
    }

    private func scheduleCPUPrimeFollowUp() {
        cpuPrimeTask?.cancel()
        cpuPrimeTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: Self.cpuPrimeDelay)
            guard let self, !Task.isCancelled, self.timer != nil else { return }
            self.cpuUsagePercent = self.sampleCPUUsage()
            self.appendHistory(self.cpuUsagePercent, to: &self.cpuHistory)
        }
    }
}
