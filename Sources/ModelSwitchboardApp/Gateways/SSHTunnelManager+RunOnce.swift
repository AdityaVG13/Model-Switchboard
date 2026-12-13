import Foundation

extension SSHTunnelManager {
    func runTunnelOnce() async -> String {
        await reallocateLocalPortIfTaken()
        stderrTail = []
        let process = makeTunnelProcess()
        let terminated = SSHInvocation.makeExitStream(process)
        attachStderr(process)
        do {
            try process.run()
        } catch {
            return "Could not run ssh: \(error.localizedDescription)"
        }
        self.process = process

        let established = await waitUntilEstablished(process: process)
        if established {
            consecutiveFailures = 0
            let establishedAt = Date()
            await transition(to: .established)
            await restoreForwardsAfterReconnect()
            await SSHInvocation.waitForExit(terminated)
            noteUnstableUptime(establishedAt: establishedAt)
        } else {
            terminateProcess()
            await SSHInvocation.waitForExit(terminated)
        }
        finishTunnelProcess()
        return await failureAfterTunnelExit()
    }
}
