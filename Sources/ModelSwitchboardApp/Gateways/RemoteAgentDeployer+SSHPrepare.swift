import Foundation
import ModelSwitchboardCore

extension RemoteAgentDeployer {
    func preparedSSHProcess(
        ssh: GatewayConfig.Connection.SSH,
        remoteCommand: String
    ) -> (Process, Pipe, Pipe, Pipe) {
        let arguments = SSHInvocation.arguments(
            to: ssh,
            extraOptions: ["-o", "ConnectTimeout=10"],
            remoteCommand: remoteCommand
        )
        return configuredSSHProcess(arguments: arguments)
    }
}
