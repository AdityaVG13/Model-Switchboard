import Foundation
import ModelSwitchboardCore

enum SSHInvocation {
    /// Tunnel and deploy add their own prefix/timeout flags. Neither may omit
    /// `--` before the destination, or rewrite BatchMode / identity / port.
    static func arguments(
        to ssh: GatewayConfig.Connection.SSH,
        prefix: [String] = [],
        extraOptions: [String] = [],
        remoteCommand: String? = nil
    ) -> [String] {
        var arguments = prefix
        arguments += ["-o", "BatchMode=yes"]
        arguments += extraOptions
        if ssh.sshPort != 22 {
            arguments += ["-p", String(ssh.sshPort)]
        }
        if let identityFile = ssh.identityFile, !identityFile.isEmpty {
            arguments += ["-i", NSString(string: identityFile).expandingTildeInPath]
        }
        if let identityAgent = ssh.identityAgent, !identityAgent.isEmpty {
            arguments += ["-o", "IdentityAgent=\(identityAgent)"]
        }
        arguments += ["--", ssh.destination]
        if let remoteCommand, !remoteCommand.isEmpty {
            arguments.append(remoteCommand)
        }
        return arguments
    }

    static func makeExitStream(_ process: Process) -> AsyncStream<Void> {
        let exited = AsyncStream<Void>.makeStream()
        process.terminationHandler = { _ in
            exited.continuation.yield(())
            exited.continuation.finish()
        }
        return exited.stream
    }

    static func waitForExit(_ stream: AsyncStream<Void>) async {
        for await _ in stream { break }
    }

    static func armDeadline(_ process: Process, timeout: TimeInterval) {
        let deadlineProcess = process
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
            if deadlineProcess.isRunning {
                deadlineProcess.terminate()
            }
        }
    }
}
