import Foundation
import ModelSwitchboardCore

/// One runtime chip on the board. Usually one runner; several when the user
/// gave them the same name in Settings (`memberIDs`).
struct RuntimeInUse: Equatable {
    let chip: DashboardFilterChip
    let profileCount: Int
    /// Runner ids (`DashboardFilterChip.runtimeID`) this chip covers, sorted.
    var memberIDs: [String] = []

    var isUnidentified: Bool { chip.id == DashboardFilterChip.unidentifiedRuntimeID }
}

extension DashboardFilterPreferences {
    /// Runtimes that at least one profile (local or any gateway) uses, most
    /// profiles first, then by label; the unidentified bucket sorts last.
    /// Derived only from live status -- no builtin name list -- so whatever
    /// runner a profile declares, or the agent discovers, becomes a chip.
    /// Runtime tags (`managed`, `gguf`, ...) are descriptors, not runtimes.
    /// `labelOverrides` (runner id -> name) are the names the user gave chips
    /// in Settings. Runners that end up with the same name (case-insensitive)
    /// merge into one chip; detection itself never merges.
    static func runtimesInUse(
        _ statuses: [ModelProfileStatus],
        labelOverrides: [String: String] = [:]
    ) -> [RuntimeInUse] {
        var counts: [String: Int] = [:]
        var labels: [String: String] = [:]
        for status in statuses {
            let id = DashboardFilterChip.runtimeID(for: status)
            counts[id, default: 0] += 1
            if labels[id] == nil {
                labels[id] = labelOverrides[id]?.nonEmptyTrimmed ?? DashboardFilterChip.runtimeLabel(for: status)
            }
        }
        let groups = Dictionary(grouping: counts.keys) { (labels[$0] ?? $0).lowercased() }
        return groups.values.map { members in
            let sorted = members.sorted()
            let id = groupChipID(sorted, labelOverrides: labelOverrides)
            return RuntimeInUse(
                chip: DashboardFilterChip(id: id, label: labels[id] ?? id),
                profileCount: members.reduce(0) { $0 + (counts[$1] ?? 0) },
                memberIDs: sorted
            )
        }
        .sorted { lhs, rhs in
            if lhs.isUnidentified != rhs.isUnidentified { return rhs.isUnidentified }
            if lhs.profileCount != rhs.profileCount { return lhs.profileCount > rhs.profileCount }
            return lhs.chip.label.localizedCaseInsensitiveCompare(rhs.chip.label) == .orderedAscending
        }
    }

    /// Id a merged chip keeps: a member the user did not rename (the runner
    /// whose own name the others adopted), else the first member. Keeping a
    /// member id means a Custom list that pinned it still finds the chip.
    static func groupChipID(_ sortedMembers: [String], labelOverrides: [String: String]) -> String {
        sortedMembers.first { labelOverrides[$0]?.nonEmptyTrimmed == nil } ?? sortedMembers.first ?? ""
    }

    /// Runner id -> id of the chip that covers it, for runners merged under
    /// one name. Runners that are their own chip are absent.
    static func runtimeAliases(
        _ statuses: [ModelProfileStatus],
        labelOverrides: [String: String]
    ) -> [String: String] {
        guard !labelOverrides.isEmpty else { return [:] }
        var aliases: [String: String] = [:]
        for runtime in runtimesInUse(statuses, labelOverrides: labelOverrides) where runtime.memberIDs.count > 1 {
            for member in runtime.memberIDs where member != runtime.chip.id {
                aliases[member] = runtime.chip.id
            }
        }
        return aliases
    }

    /// Automatic strip: All, Running, then identified runtimes in use.
    static func automaticChipIDs(
        statuses: [ModelProfileStatus],
        labelOverrides: [String: String] = [:]
    ) -> [String] {
        let runtimes = runtimesInUse(statuses, labelOverrides: labelOverrides)
            .filter { !$0.isUnidentified }
            .map(\.chip.id)
        return Array(([DashboardFilterChip.all.id, DashboardFilterChip.running.id] + runtimes).prefix(maxChips))
    }

    static func isAutomatic(raw: String) -> Bool {
        guard let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([String].self, from: data),
              !decoded.isEmpty
        else { return true }
        return decoded == [automaticSentinel]
    }

    /// One-shot: the untouched pre-automatic default becomes automatic, so a
    /// fresh install and an upgraded one both follow the runtimes in use.
    /// A list the user actually edited is left alone.
    static func migrateLegacyDefault(in defaults: UserDefaults) {
        let key = DashboardAppearanceKeys.filterChips
        guard let raw = defaults.string(forKey: key),
              let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([String].self, from: data),
              decoded == legacyDefaultChipIDs
        else { return }
        defaults.set(automaticRaw, forKey: key)
    }

    /// Chips the dashboard strip shows for a stored preference.
    static func stripChips(
        raw: String,
        statuses: [ModelProfileStatus],
        labelOverrides: [String: String] = [:]
    ) -> [DashboardFilterChip] {
        let ids = isAutomatic(raw: raw)
            ? automaticChipIDs(statuses: statuses, labelOverrides: labelOverrides)
            : decodeChipIDs(raw)
        return chips(fromIDs: ids, statuses: statuses, labelOverrides: labelOverrides)
    }

    /// User-given chip names, stored as a JSON object of chip id -> name.
    static func decodeLabelOverrides(_ raw: String) -> [String: String] {
        guard let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([String: String].self, from: data)
        else { return [:] }
        return decoded.filter { !$0.value.trimmed.isEmpty }
    }

    /// Sets (or, for an empty name, clears) the user-given name of every
    /// runner a chip covers, so a merged chip renames or splits as one.
    /// Applies a name typed in Settings to every runner `chipID` covers. Another
    /// chip's name merges them; an empty name, or a runner's own detected
    /// name, removes that runner's override (so a later detection change is
    /// never pinned to today's label).
    static func renaming(_ raw: String, chipID: String, to name: String, statuses: [ModelProfileStatus]) -> String {
        var overrides = decodeLabelOverrides(raw)
        let members = runtimesInUse(statuses, labelOverrides: overrides).first { $0.chip.id == chipID }?.memberIDs ?? []
        let detected = Dictionary(
            runtimesInUse(statuses).map { ($0.chip.id, $0.chip.label) }, uniquingKeysWith: { first, _ in first }
        )
        let trimmed = name.trimmed
        for id in members.isEmpty ? [chipID] : members {
            overrides[id] = trimmed.isEmpty || trimmed == detected[id] ? nil : trimmed
        }
        guard let data = try? JSONEncoder().encode(overrides),
              let text = String(data: data, encoding: .utf8)
        else { return raw }
        return text
    }
}
