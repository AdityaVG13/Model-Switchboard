import Foundation
import ModelSwitchboardCore

/// Dashboard filter chip: fixed All/Running plus one chip per runtime in use.
/// Runtime chip ids are `runtime:<canonical runtime id>` as reported by the
/// controller/agent, so matching never depends on a display label.
struct DashboardFilterChip: Hashable, Identifiable, Codable, Sendable {
    let id: String
    let label: String

    static let all = DashboardFilterChip(id: "all", label: "All")
    static let running = DashboardFilterChip(id: "running", label: "Running")
    static let unidentifiedRuntimeID = "runtime:unknown"

    /// Runtime id the controller/agent uses for launcher profiles
    /// (`RUNTIME=command`/`custom`). These are grouped by the program they run,
    /// which the backend resolves into `runtime_label`.
    static let launcherRuntime = "command"

    /// Labels a backend uses for a launcher it could not see through (a shell
    /// script, a container without an image name). "Custom command" is what
    /// agents and controllers before 2.1 sent for every launcher.
    static let genericLauncherLabels: Set<String> = ["custom", "custom command"]
    static let genericLauncherID = "runtime:custom"

    static func runtimeID(for status: ModelProfileStatus) -> String {
        let runtime = status.runtime.nonEmptyTrimmed?.lowercased() ?? "unknown"
        guard runtime == launcherRuntime else { return "runtime:\(runtime)" }
        guard let program = status.runtimeLabel?.nonEmptyTrimmed?.lowercased(),
              !genericLauncherLabels.contains(program)
        else { return genericLauncherID }
        return "runtime:\(program)"
    }

    static func runtimeLabel(for status: ModelProfileStatus) -> String {
        switch runtimeID(for: status) {
        case unidentifiedRuntimeID: return "Unidentified"
        case genericLauncherID: return "Custom"
        default: return status.runtimeLabel.nonEmptyTrimmed ?? status.runtime.trimmed
        }
    }
}
