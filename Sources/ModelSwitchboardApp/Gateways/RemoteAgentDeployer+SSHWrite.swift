import Darwin
import Foundation

extension RemoteAgentDeployer {
    func writeSSHStdin(_ stdinPipe: Pipe, data: Data, errorBox: PipeBox) {
        DispatchQueue.global().async {
            let handle = stdinPipe.fileHandleForWriting
            // Darwin: write(2) to a closed pipe raises SIGPIPE unless the fd opts out.
            _ = fcntl(handle.fileDescriptor, F_SETNOSIGPIPE, 1)
            do {
                try handle.write(contentsOf: data)
                try handle.close()
            } catch {
                errorBox.append(
                    Data("stdin write failed: \(error.localizedDescription)\n".utf8)
                )
            }
        }
    }
}
