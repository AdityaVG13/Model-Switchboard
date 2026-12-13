import Foundation
import ModelSwitchboardCore

extension RemoteAgentDeployer {
    func installerInvocation(
        remotePort: Int,
        useTailscale: Bool,
        profilesDirectory: String?,
        upgrade: Bool = false
    ) -> (prefix: String, flags: String) {
        var flags = ["--port \(remotePort)"]
        if useTailscale { flags.append("--tailscale") }
        // --upgrade keeps the host's bind/port/token; other flags apply only on first install.
        if upgrade { flags.append("--upgrade") }
        var remotePrefix = ""
        if let trimmed = profilesDirectory.nonEmptyTrimmed {
            // Env, not argv, so spaces and quotes in the path stay out of shell parsing.
            remotePrefix =
                "MODEL_SWITCHBOARD_PROFILES_DIR=\(Self.shellSingleQuoted(trimmed)) "
            if Self.isSimpleShellPath(trimmed) {
                flags.append("--profiles-dir \(trimmed)")
            }
        }
        return (remotePrefix, flags.joined(separator: " "))
    }
}
