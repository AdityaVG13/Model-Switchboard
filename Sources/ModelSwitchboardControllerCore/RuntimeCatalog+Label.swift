import Foundation
import ModelSwitchboardCore

extension RuntimeCatalog {
    /// Process wrappers that pass through to the next program on the line.
    static let transparentWrappers: Set<String> = [
        "env", "exec", "nohup", "nice", "sudo", "taskset", "numactl", "stdbuf", "timeout",
    ]

    /// Shells, interpreters and containers. They front a server rather than
    /// being one, so a launcher hidden behind them stays "Custom" instead of
    /// being labelled "docker" or "python3".
    static let opaqueWrappers: Set<String> = [
        "bash", "sh", "zsh", "docker", "podman", "uv", "uvx", "conda", "node", "bun",
    ]

    /// Label shown for a profile's runtime (dashboard chips, row subtitles).
    ///
    /// Order: `RUNTIME_LABEL` (the user's own name) -> for launcher profiles
    /// (`RUNTIME=command`/`custom`) the program the launcher runs -> the
    /// catalog label -> the runtime id. Mirrored by `Profile.runtime_label`
    /// in `RemoteAgent/agent_core.py`; keep the two in step.
    static func displayLabel(for profile: ControllerProfile, catalogLabel: String) -> String {
        if let override = profile["RUNTIME_LABEL"]?.trimmed, !override.isEmpty {
            return override
        }
        if profile.runtime == "command", let program = launcherProgram(profile) {
            return program
        }
        return catalogLabel
    }

    static func launcherProgram(_ profile: ControllerProfile) -> String? {
        for command in [profile["SERVER_BIN"], profile["START_COMMAND"]].compactMap({ $0 }) {
            if let name = programName(inCommand: command) { return name }
        }
        return nil
    }

    /// First real program in a shell command line: skips `exec`, `env`-style
    /// wrappers, `VAR=value` assignments and wrapper flags. A `docker|podman
    /// run` is named after its image. Nil when the command hands off to a
    /// script, an interpreter, or an unnamed container. Mirrors
    /// `launcher_program_name` / `_container_server_command` in the agent.
    static func programName(inCommand command: String) -> String? {
        let quotes = CharacterSet(charactersIn: "\"'")
        let tokens = command.split(whereSeparator: \.isWhitespace)
            .map { String($0).trimmingCharacters(in: quotes) }
        for (index, token) in tokens.enumerated() {
            if token.isEmpty || token.hasPrefix("-") || isAssignment(token)
                || token.allSatisfy(\.isNumber)
            {
                continue
            }
            if token.contains("$") { return nil }
            let name = URL(fileURLWithPath: NSString(string: token).expandingTildeInPath).lastPathComponent
            let lowered = name.lowercased()
            if transparentWrappers.contains(lowered) { continue }
            if ["docker", "podman"].contains(lowered) {
                return containerImageName(Array(tokens[(index + 1)...]))
            }
            if opaqueWrappers.contains(lowered) || lowered.hasPrefix("python") || lowered.hasSuffix(".sh") {
                return nil
            }
            return name
        }
        return nil
    }

    /// `docker run` options that take no value; every other option consumes
    /// the next token unless written `--opt=value`.
    static let containerBoolOptions: Set<String> = [
        "--rm", "--init", "--privileged", "--read-only", "--detach", "--interactive",
        "--tty", "--publish-all", "--no-healthcheck", "--oom-kill-disable",
    ]

    /// Image repository name (no registry, tag or digest) of `run ... IMAGE`.
    static func containerImageName(_ arguments: [String]) -> String? {
        guard arguments.first == "run" else { return nil }
        var index = 1
        while index < arguments.count {
            let token = arguments[index]
            if token.hasPrefix("--") {
                index += token.contains("=") || containerBoolOptions.contains(token) ? 1 : 2
            } else if token.hasPrefix("-"), token.count > 1 {
                index += Set(token.dropFirst()).isSubset(of: Set("dirtP")) ? 1 : 2
            } else {
                break
            }
        }
        guard index < arguments.count, !arguments[index].contains("$") else { return nil }
        let reference = arguments[index].split(separator: "@").first.map(String.init) ?? ""
        let repository = reference.split(separator: "/").last.map(String.init) ?? ""
        let image = repository.split(separator: ":").first.map(String.init) ?? ""
        return image.isEmpty ? nil : image
    }

    static func isAssignment(_ token: String) -> Bool {
        guard let equals = token.firstIndex(of: "="), equals != token.startIndex else { return false }
        return token[..<equals].allSatisfy { $0 == "_" || $0.isLetter || $0.isNumber }
    }
}
