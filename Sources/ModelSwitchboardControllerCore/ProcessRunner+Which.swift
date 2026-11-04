import Foundation

extension ProcessRunner {
  /// In-process `command -v`: first executable `name` on `searchPath`.
  ///
  /// Replaces shelling out to `/usr/bin/which`, which returned 1 for binaries
  /// that `command -v` (the launcher's own lookup) resolves -- the doctor then
  /// flagged working profiles as "not found in controller PATH". Entries that
  /// are dangling symlinks or non-executable are skipped, matching the shell.
  public static func which(
    _ name: String,
    searchPath: String? = ProcessInfo.processInfo.environment["PATH"],
    fileManager: FileManager = .default
  ) -> String? {
    guard !name.isEmpty, !name.contains("/") else { return nil }
    for directory in (searchPath ?? "").split(separator: ":") where !directory.isEmpty {
      let candidate = URL(fileURLWithPath: String(directory), isDirectory: true)
        .appendingPathComponent(name).path
      if fileManager.isExecutableFile(atPath: candidate) { return candidate }
    }
    return nil
  }
}
