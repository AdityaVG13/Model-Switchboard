import Foundation
import ServiceManagement

extension ControllerServiceManager {
    func registerIfNeeded(_ service: SMAppService) throws {
        switch service.status {
        // `.notFound` is also what Background Task Management reports for an
        // agent that has simply never been registered ("record not found"),
        // e.g. after a reinstall or re-sign. Skipping it left the controller
        // running only as the app's detached child, never as the KeepAlive
        // LaunchAgent. A bundle genuinely missing the plist makes register()
        // throw, which recoverFromRegistrationFailure already handles.
        case .notRegistered, .notFound:
            try service.register()
        case .requiresApproval, .enabled:
            break
        @unknown default:
            break
        }
        attemptedRegistration = true
    }
}
