import Foundation
import Testing
@testable import ModelSwitchboardApp

@MainActor
struct ControllerServiceManagerTests {
    @Test func ensureRegisteredReportsMissingEmbeddedControllerForIncompleteBundle() async throws {
        let tempRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("ControllerServiceManagerTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempRoot) }

        let manager = ControllerServiceManager(
            bundle: ControllerBundleLayout(
                resourceURL: tempRoot.appendingPathComponent("Resources", isDirectory: true),
                bundleURL: tempRoot
            )
        )

        #expect(manager.bundledServiceAvailable == false)
        let diagnostic = try #require(await manager.ensureRegistered())
        #expect(diagnostic.localizedCaseInsensitiveContains("missing the embedded controller"))
        #expect(manager.lastDiagnostic == diagnostic)
        // Repeated calls must keep reporting; a one-shot flag used to hide this
        // after the first LaunchAgent / Login Items failure.
        #expect(await manager.ensureRegistered() == diagnostic)
        #expect(await manager.ensureRegistered() == diagnostic)
    }

    /// A DMG drag-upgrade replaces the app but macOS keeps the KeepAlive
    /// controller agent running the old binary. The app restarts it when the
    /// bundled binary landed on disk after the running process started.
    @Test func staleControllerAgentIsDetectedFromLaunchdAndBinaryTimes() {
        let print = """
        gui/501/io.modelswitchboard.controller = {
        \tactive count = 1
        \tstate = running
        \tprogram = /Users/a/Applications/Model Switchboard.app/Contents/Resources/ModelSwitchboardController
        \tpid = 38156
        \tlast exit code = (never exited)
        }
        """
        #expect(ControllerServiceManager.launchdPID(fromPrint: print) == 38156)
        #expect(ControllerServiceManager.launchdPID(fromPrint: "state = not running\n") == nil)

        let started = Date(timeIntervalSince1970: 1_000_000)
        #expect(ControllerServiceManager.controllerIsStale(processStartedAt: started, binaryChangedAt: started.addingTimeInterval(60)))
        #expect(!ControllerServiceManager.controllerIsStale(processStartedAt: started, binaryChangedAt: started.addingTimeInterval(-60)))
        #expect(!ControllerServiceManager.controllerIsStale(processStartedAt: nil, binaryChangedAt: started))
    }
}
