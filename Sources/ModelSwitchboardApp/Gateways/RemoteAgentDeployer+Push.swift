import Foundation
import ModelSwitchboardCore

extension RemoteAgentDeployer {
    func pushAgentModules(to ssh: GatewayConfig.Connection.SSH) async throws {
        for (step, file, data) in try agentModulePayloads() {
            _ = try await runSSH(
                ssh: ssh,
                step: step,
                remoteCommand: remoteReplaceCommand(file),
                stdin: data
            )
        }
    }
}
