import Foundation
import ModelSwitchboardCore

extension RemoteAgentDeployer {
    /// Pushes the agent modules and runs the installer on the gateway host. With
    /// `useTailscale` the agent is set up bound to the host's tailnet address
    /// and the returned pairing link describes a direct (tunnel-less) gateway.
    func deploy(
        to ssh: GatewayConfig.Connection.SSH,
        useTailscale: Bool = false,
        profilesDirectory: String? = nil,
        upgrade: Bool = false
    ) async throws -> Result {
        guard resourcesAvailable else { throw DeployError.missingResources }
        if ssh.hasUnsafeDestination {
            throw DeployError.sshFailed(
                step: "validate",
                message: GatewayConfig.Connection.SSH.unsafeDestinationMessage
            )
        }
        let installerData = try Data(contentsOf: installerURL)
        try await pushAgentModules(to: ssh)
        let invocation = installerInvocation(
            remotePort: ssh.remotePort,
            useTailscale: useTailscale,
            profilesDirectory: profilesDirectory,
            upgrade: upgrade
        )
        let output = try await runSSH(
            ssh: ssh,
            step: "run installer",
            remoteCommand: "\(invocation.prefix)bash -s -- \(invocation.flags)",
            stdin: installerData
        )

        let pairingLink = pairingLink(from: output)
        let authToken = Self.extractAuthToken(from: output)
        return Result(pairingLink: pairingLink, authToken: authToken, log: output)
    }
}
