import Darwin
import Foundation

extension ControllerServiceManager {
    nonisolated static let controllerAgentLabel = "io.modelswitchboard.controller"

    nonisolated static func controllerAgentServiceTarget(uid: uid_t = getuid()) -> String {
        "gui/\(uid)/\(controllerAgentLabel)"
    }

    /// A DMG drag-upgrade swaps the app bundle, but macOS keeps the KeepAlive
    /// controller agent running the binary it started with, so the board
    /// talks to the previous version until logout. When the bundled binary
    /// changed on disk after the running agent started, kickstart the agent
    /// onto the new binary. `install.sh` does the same for source installs.
    func restartControllerAgentIfStale() async {
        guard let binary = bundle.controllerBinaryURL else { return }
        let target = Self.controllerAgentServiceTarget()
        let stale: Bool = await Task.detached {
            guard let output = Self.launchctl(["print", target]),
                  let pid = Self.launchdPID(fromPrint: output)
            else { return false }
            return Self.controllerIsStale(
                processStartedAt: Self.processStartDate(pid: pid),
                binaryChangedAt: Self.statusChangeDate(of: binary)
            )
        }.value
        guard stale else { return }
        Self.logger.info("Controller agent predates the bundled binary; restarting it")
        _ = await Task.detached { Self.launchctl(["kickstart", "-k", target]) }.value
        await waitForController(timeoutSeconds: 3)
    }

    /// `pid = N` from `launchctl print`; nil when the job is not running.
    nonisolated static func launchdPID(fromPrint output: String) -> Int32? {
        for line in output.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("pid = ") else { continue }
            return Int32(trimmed.dropFirst("pid = ".count))
        }
        return nil
    }

    /// Stale when the binary's inode changed after the process started. The
    /// status-change time (ctime) is set by the copy that installed it --
    /// unlike mtime, which Finder and ditto carry over from the build.
    nonisolated static func controllerIsStale(processStartedAt: Date?, binaryChangedAt: Date?) -> Bool {
        guard let processStartedAt, let binaryChangedAt else { return false }
        return binaryChangedAt > processStartedAt.addingTimeInterval(1)
    }

    nonisolated static func processStartDate(pid: Int32) -> Date? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(info.pbi_start_tvsec))
    }

    nonisolated static func statusChangeDate(of url: URL) -> Date? {
        var status = stat()
        guard stat(url.path, &status) == 0 else { return nil }
        return Date(timeIntervalSince1970: TimeInterval(status.st_ctimespec.tv_sec))
    }

    /// Runs launchctl with a hard 5s cap (a wedged launchd must not hang the
    /// app); returns stdout on exit status 0.
    nonisolated static func launchctl(_ arguments: [String]) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = arguments
        let output = Pipe()
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return nil }
        let deadline = DispatchTime.now() + 5
        DispatchQueue.global().asyncAfter(deadline: deadline) {
            if process.isRunning { process.terminate() }
        }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        return String(decoding: data, as: UTF8.self)
    }
}
