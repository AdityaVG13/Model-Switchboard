import Foundation
import ModelSwitchboardCore

enum DashboardFilterPreferences {
    static let maxChips = 6
    /// Explicit-mode floor when a stored list sanitizes to nothing.
    static let defaultChipIDs = ["all", "running"]

    /// Stored value meaning "follow the runtimes in use" (the default). The
    /// strip is derived from live profiles, so a new runner shows up without a
    /// hardcoded name list.
    static let automaticSentinel = "auto"
    static let automaticRaw = "[\"auto\"]"

    /// The pre-automatic shipped default. Nobody chose it deliberately, so it
    /// reads as automatic rather than pinning MLX/llama.cpp forever.
    static let legacyDefaultChipIDs = ["all", "running", "runtime:mlx", "runtime:llama.cpp"]

    static func decodeChipIDs(_ raw: String) -> [String] {
        guard let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([String].self, from: data),
              !decoded.isEmpty
        else {
            return defaultChipIDs
        }
        return sanitize(decoded)
    }

    static func encodeChipIDs(_ ids: [String]) -> String {
        let sanitized = sanitize(ids)
        guard let data = try? JSONEncoder().encode(sanitized),
              let text = String(data: data, encoding: .utf8)
        else {
            return "[\"all\",\"running\"]"
        }
        return text
    }

    /// Keep All first, Running second when present, drop junk, cap at maxChips.
    static func sanitize(_ ids: [String]) -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        pinBuiltinChips(from: ids, seen: &seen, out: &out)
        appendRuntimeIDs(from: ids, seen: &seen, out: &out)
        return finalizedFilterIDs(out)
    }
}
