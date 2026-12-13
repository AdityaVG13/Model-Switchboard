import Darwin
import Foundation
import ModelSwitchboardCore

extension DoctorService {
  /// launchd domain target for the controller agent, e.g.
  /// `gui/501/io.modelswitchboard.controller`.
  static func launchAgentServiceTarget(uid: uid_t) -> String {
    "gui/\(uid)/io.modelswitchboard.controller"
  }

  func assembledReport(
    loaded: [String: ControllerProfile],
    diagnostics: [ProfileDiagnostic],
    findings: [DoctorFinding]
  ) -> DoctorReport {
    let integrations = service.integrationStatus()
    let plist = FileManager.default.homeDirectoryForCurrentUser
      .appendingPathComponent("Library/LaunchAgents/io.modelswitchboard.controller.plist")
    let launchAgentRunning =
      (try? ProcessRunner.run(
        "/bin/launchctl", ["print", Self.launchAgentServiceTarget(uid: getuid())], check: false
      ).status) == 0
    return DoctorReport(
      controller: ControllerHeartbeat(
        url: "http://\(service.configuration.host):\(service.configuration.port)/api/status",
        reachable: true,
        profiles: loaded.count,
        integrations: integrations.count
      ),
      launchAgent: LaunchAgentStatus(
        plistPath: plist.path,
        // The app registers the agent from its own bundle via SMAppService,
        // so the legacy ~/Library/LaunchAgents plist is absent on current
        // installs; a loaded job is installed by definition.
        installed: launchAgentRunning || fileManager.fileExists(atPath: plist.path),
        running: launchAgentRunning
      ),
      integrations: integrations,
      profilesDirectory: service.configuration.profilesDirectory.path,
      controllerRoot: service.configuration.root.path,
      profiles: diagnostics,
      schemaVersion: "1",
      doctorContractVersion: "1.0",
      toolVersion: toolVersion(),
      generatedAt: ISO8601DateFormatter().string(from: Date()),
      findings: findings,
      nextSteps: findings.prefix(5).compactMap(\.remediation)
    )
  }
}
