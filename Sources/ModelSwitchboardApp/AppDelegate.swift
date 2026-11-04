import AppKit
import Darwin

extension Notification.Name {
    /// The app was opened again while already running (Finder, Spotlight,
    /// Raycast, `model-switchboardctl open-app`).
    static let modelSwitchboardReopenRequested = Notification.Name("io.modelswitchboard.reopen-requested")
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Darwin: a closed-pipe write otherwise terminates the process.
        signal(SIGPIPE, SIG_IGN)
        NSApp.setActivationPolicy(.accessory)
    }

    /// A menu bar app has no window to bring forward, so re-opening it used
    /// to do nothing visible. Show the dashboard instead.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        NotificationCenter.default.post(name: .modelSwitchboardReopenRequested, object: nil)
        return false
    }
}
