import Foundation
import ServiceManagement

extension ControllerServiceManager {
    static let launchAgentStartupTimeoutSeconds: TimeInterval = 1.5
    static let detachedStartupTimeoutSeconds: TimeInterval = 2.0

    func waitAfterRegistration(_ service: SMAppService, firstAttempt: Bool) async {
        if service.status == .enabled {
            await waitForController(timeoutSeconds: Self.launchAgentStartupTimeoutSeconds)
            if await isControllerReachable() { return }
            let target = Self.controllerAgentServiceTarget()
            await recoverEnabledUnreachableController(
                isLaunchdLoaded: {
                    await Task.detached { Self.launchctl(["print", target]) != nil }.value
                },
                kickstart: {
                    _ = await Task.detached { Self.launchctl(["kickstart", "-k", target]) }.value
                },
                reregister: {
                    try? await service.unregister()
                    try service.register()
                },
                waitForReachable: { timeout in
                    await self.waitForController(timeoutSeconds: timeout)
                    return await self.isControllerReachable()
                },
                launchDetached: {
                    await self.launchDetachedControllerIfNeeded()
                }
            )
        } else if firstAttempt {
            await launchDetachedControllerIfNeeded()
            await waitForController(timeoutSeconds: Self.detachedStartupTimeoutSeconds)
        }
    }

    func recoverEnabledUnreachableController(
        isLaunchdLoaded: () async -> Bool,
        kickstart: () async -> Void,
        reregister: () async throws -> Void,
        waitForReachable: (TimeInterval) async -> Bool,
        launchDetached: () async -> Void
    ) async {
        if await isLaunchdLoaded() {
            Self.logger.info("Controller agent is enabled in BTM and loaded in launchd; kickstarting")
            await kickstart()
        } else {
            Self.logger.info("Controller agent is enabled in BTM but missing from launchd; re-registering")
            do {
                try await reregister()
            } catch {
                Self.logger.error(
                    "Controller re-registration failed: \(error.localizedDescription, privacy: .public)"
                )
            }
        }
        if await waitForReachable(Self.launchAgentStartupTimeoutSeconds) { return }
        await launchDetached()
        _ = await waitForReachable(Self.detachedStartupTimeoutSeconds)
    }

    func recoverFromRegistrationFailure(_ error: Error) async {
        Self.logger.error(
            "Controller registration failed: \(error.localizedDescription, privacy: .public)"
        )
        lastDiagnostic =
            "Could not register the local controller. Enable Model Switchboard in System Settings → General → Login Items & Extensions, then open the menu again."
        if !(await isControllerReachable()) {
            await launchDetachedControllerIfNeeded()
            await waitForController(timeoutSeconds: Self.detachedStartupTimeoutSeconds)
            if await isControllerReachable() {
                lastDiagnostic = nil
            }
        }
    }
}
