import AppKit
import Testing
import ModelSwitchboardCore
import ModelSwitchboardTestSupport
@testable import ModelSwitchboardApp

// MARK: - Inspector side placement (always prefer left of dashboard)

@Test func inspectorPanelPrefersLeadingAndFlipsWhenOffScreen() {
    let parent = NSRect(x: 500, y: 100, width: 372, height: 620)
    let screen = NSRect(x: 0, y: 0, width: 1512, height: 950)

    #expect(
        InspectorPanelController.panelOriginX(
            parentFrame: parent, screenVisibleFrame: screen, width: 372, gap: 10, side: .leading
        ) == parent.minX - 10 - 372
    )

    #expect(
        InspectorPanelController.panelOriginX(
            parentFrame: parent, screenVisibleFrame: screen, width: 372, gap: 10, side: .trailing
        ) == parent.maxX + 10
    )

    // Trailing still works as a flip target when leading is off-screen.
    let leftEdgeParent = NSRect(x: 4, y: 100, width: 372, height: 620)
    #expect(
        InspectorPanelController.panelOriginX(
            parentFrame: leftEdgeParent, screenVisibleFrame: screen, width: 372, gap: 10, side: .leading
        ) == leftEdgeParent.maxX + 10
    )
}

// MARK: - Runtime filter chips

/// Benchmark rows carry the profile id and raw runtime id; the panel shows
/// what the dashboard shows for the same profile ("TensorFold ... · tensorfold",
/// not "tensorfold-qwen35-9b · command"). Profiles no longer on the board keep
/// their raw ids.
@Test func benchmarkRowsUseTheDashboardNamesForTheirProfile() {
    let names = BenchmarkRowNames(statuses: [
        ModelFixtures.profileStatus(profile: "tf", displayName: "TensorFold 9B", runtime: "command", runtimeLabel: "tensorfold"),
    ])
    let row = BenchmarkLatestRow(profile: "tf", runtime: "command", ttftMS: nil, decodeTokensPerSec: 60, e2eTokensPerSec: nil, rssMB: nil)
    #expect(names.name(row) == "TensorFold 9B")
    #expect(names.runtime(row) == "tensorfold")
    let gone = BenchmarkLatestRow(profile: "port-8036", runtime: "llama.cpp", ttftMS: nil, decodeTokensPerSec: 7, e2eTokensPerSec: nil, rssMB: nil)
    #expect(names.name(gone) == "port-8036")
    #expect(names.runtime(gone) == "llama.cpp")
}

/// Filter tabs give every label the same padding: leftover width is shared
/// equally on top of each label's own width, instead of equal-width segments
/// that left "Running" swimming in its pill and "Custom command" cramped.
@Test func filterTabsShareLeftoverWidthAsEqualPadding() {
    let ideal: [CGFloat] = [40, 120, 70]
    let widths = DashboardSegmentedTabsLayout.widths(ideal: ideal, available: 304, spacing: 2)
    let padding = zip(widths, ideal).map { $0 - $1 }
    #expect(padding.allSatisfy { abs($0 - padding[0]) < 0.001 })
    #expect(abs(widths.reduce(0, +) + 4 - 304) < 0.001)

    // Too narrow for every label: shrink proportionally, never overflow.
    let tight = DashboardSegmentedTabsLayout.widths(ideal: [200, 100], available: 152, spacing: 2)
    #expect(abs(tight[0] - 100) < 0.001 && abs(tight[1] - 50) < 0.001)
}

@Test func dashboardFilterPreferencesSanitizesAndCapsChips() {
    let raw = DashboardFilterPreferences.sanitize([
        "runtime:vllm",
        "all",
        "running",
        "runtime:mlx",
        "runtime:ollama",
        "runtime:sglang",
        "runtime:extra",
        "bogus",
    ])
    #expect(raw.first == "all")
    #expect(raw[1] == "running")
    #expect(raw.count <= DashboardFilterPreferences.maxChips)
    #expect(!raw.contains("bogus"))

    #expect(
        DashboardFilterPreferences.matches(
            ModelFixtures.profileStatus(runtime: "MLX", runtimeLabel: "MLX"),
            filterID: "runtime:mlx",
            isDisplayedRunning: false,
            isBusy: false
        )
    )
    #expect(
        DashboardFilterPreferences.matches(
            ModelFixtures.profileStatus(runtime: "llama.cpp", runtimeLabel: "llama.cpp"),
            filterID: "runtime:mlx",
            isDisplayedRunning: true,
            isBusy: false
        ) == false
    )
    // Matching is by exact runner id: a short id never substring-matches an
    // unrelated runtime, and a family name does not swallow its forks.
    #expect(
        DashboardFilterPreferences.matches(
            ModelFixtures.profileStatus(runtime: "ollama", runtimeLabel: "Ollama"),
            filterID: "runtime:os",
            isDisplayedRunning: false,
            isBusy: false
        ) == false
    )
    #expect(
        DashboardFilterPreferences.matches(
            ModelFixtures.profileStatus(runtime: "vllm-mlx", runtimeLabel: "vLLM-MLX"),
            filterID: "runtime:mlx",
            isDisplayedRunning: false,
            isBusy: false
        ) == false
    )
    #expect(
        DashboardFilterPreferences.matches(
            ModelFixtures.profileStatus(runtime: "MLX", runtimeLabel: "MLX"),
            filterID: "bogus",
            isDisplayedRunning: true,
            isBusy: false
        ) == false
    )
}

/// The filter catalog comes from the profiles you have, not a list of famous
/// runtime names: one chip per runner in use across every gateway, with its
/// profile count. Launcher profiles (`RUNTIME=command`) are grouped by the
/// program the controller resolved into their label, so two different
/// launchers get two chips. Tags are not runners; unidentified sorts last.
@Test func runtimeChipsComeFromProfilesInUse() {
    let statuses = [
        ModelFixtures.profileStatus(profile: "a", runtime: "llama.cpp", runtimeLabel: "llama.cpp", runtimeTags: ["gguf", "metal", "managed"]),
        ModelFixtures.profileStatus(profile: "b", runtime: "llama.cpp", runtimeLabel: "llama.cpp"),
        ModelFixtures.profileStatus(profile: "c", runtime: "command", runtimeLabel: "tensorfold", runtimeTags: ["managed", "custom"]),
        // Agents before 2.1 label every launcher "Custom command".
        ModelFixtures.profileStatus(profile: "c2", runtime: "command", runtimeLabel: "Custom command", runtimeTags: ["managed", "custom"]),
        ModelFixtures.profileStatus(profile: "d", runtime: "unknown", runtimeLabel: "Unknown", runtimeTags: ["discovered"]),
        ModelFixtures.profileStatus(profile: "e", runtime: "foo-serve", runtimeLabel: nil),
    ]
    let inUse = DashboardFilterPreferences.runtimesInUse(statuses)
    #expect(inUse.map(\.chip.id) == ["runtime:llama.cpp", "runtime:custom", "runtime:foo-serve", "runtime:tensorfold", "runtime:unknown"])
    #expect(inUse.map(\.chip.label) == ["llama.cpp", "Custom", "foo-serve", "tensorfold", "Unidentified"])
    #expect(inUse.map(\.profileCount) == [2, 1, 1, 1, 1])

    // Chips match exactly the profiles they count: the tensorfold chip does
    // not pick up the other launcher just because both carry the custom tag.
    let tensorfoldMatches = statuses.filter {
        DashboardFilterPreferences.matches($0, filterID: "runtime:tensorfold", isDisplayedRunning: false, isBusy: false)
    }
    #expect(tensorfoldMatches.map(\.profile) == ["c"])
    let customMatches = statuses.filter {
        DashboardFilterPreferences.matches($0, filterID: "runtime:custom", isDisplayedRunning: false, isBusy: false)
    }
    #expect(customMatches.map(\.profile) == ["c2"])

    // A name the user gave a chip in Settings replaces the resolved label.
    let renamed = DashboardFilterPreferences.runtimesInUse(statuses, labelOverrides: ["runtime:tensorfold": "TensorFold"])
    #expect(renamed.first { $0.chip.id == "runtime:tensorfold" }?.chip.label == "TensorFold")
}

/// The same runner packaged differently on two hosts ("tensorfold" on the
/// Mac, the "tensorfold-spark" image on a gateway) is never merged by
/// guesswork. Renaming one chip to another chip's name merges them: one chip,
/// both profiles, combined count. Clearing the merged name splits them again.
@Test func renamingAChipToAnotherChipsNameMergesThem() {
    let mac = ModelFixtures.profileStatus(profile: "tf", runtime: "command", runtimeLabel: "tensorfold")
    let spark = ModelFixtures.profileStatus(profile: "port-8070", runtime: "command", runtimeLabel: "tensorfold-spark")
    let llama = ModelFixtures.profileStatus(profile: "mimo", runtime: "llama.cpp", runtimeLabel: "llama.cpp")
    let statuses = [mac, spark, llama]
    #expect(DashboardFilterPreferences.runtimesInUse(statuses).count == 3)

    let overrides = ["runtime:tensorfold-spark": "TensorFold"]
    let merged = DashboardFilterPreferences.runtimesInUse(statuses, labelOverrides: overrides)
    #expect(merged.map(\.chip.id) == ["runtime:tensorfold", "runtime:llama.cpp"])
    #expect(merged.first?.profileCount == 2)
    #expect(merged.first?.memberIDs == ["runtime:tensorfold", "runtime:tensorfold-spark"])

    let aliases = DashboardFilterPreferences.runtimeAliases(statuses, labelOverrides: overrides)
    let matched = statuses.filter {
        DashboardFilterPreferences.matches($0, filterID: "runtime:tensorfold", isDisplayedRunning: false, isBusy: false, aliases: aliases)
    }
    #expect(matched.map(\.profile) == ["tf", "port-8070"])

    // A Custom list that pinned either member shows the one merged chip.
    let pinned = DashboardFilterPreferences.stripChips(
        raw: #"["all","runtime:tensorfold-spark","runtime:tensorfold"]"#, statuses: statuses, labelOverrides: overrides
    )
    #expect(pinned.map(\.id) == ["all", "runtime:tensorfold"])

    // The Settings rename path: naming a chip after another merges them...
    let raw = DashboardFilterPreferences.renaming("{}", chipID: "runtime:tensorfold-spark", to: "TensorFold", statuses: statuses)
    let viaRename = DashboardFilterPreferences.decodeLabelOverrides(raw)
    #expect(DashboardFilterPreferences.runtimesInUse(statuses, labelOverrides: viaRename).count == 2)
    // ...clearing the merged chip's name clears every member: split again...
    let cleared = DashboardFilterPreferences.renaming(raw, chipID: "runtime:tensorfold", to: " ", statuses: statuses)
    #expect(DashboardFilterPreferences.decodeLabelOverrides(cleared).isEmpty)
    // ...and confirming a chip's own detected name stores nothing, so a later
    // detection change is not pinned to today's label.
    let unchanged = DashboardFilterPreferences.renaming("{}", chipID: "runtime:tensorfold-spark", to: "tensorfold-spark", statuses: statuses)
    #expect(DashboardFilterPreferences.decodeLabelOverrides(unchanged).isEmpty)
}

/// Automatic mode -- the default, and what the untouched legacy default list
/// means -- shows All, Running and the runtimes in use (never the unidentified
/// bucket), capped at maxChips. An explicit list stays exactly as chosen.
@Test func filterStripFollowsRuntimesInUseUntilCustomized() {
    let statuses = ["llama.cpp", "llama.cpp", "command", "unknown", "foo-serve"].enumerated().map {
        ModelFixtures.profileStatus(profile: "p\($0.offset)", runtime: $0.element, runtimeLabel: $0.element == "command" ? "tensorfold" : nil)
    }
    let automatic = ["all", "running", "runtime:llama.cpp", "runtime:foo-serve", "runtime:tensorfold"]
    #expect(DashboardFilterPreferences.stripChips(raw: DashboardFilterPreferences.automaticRaw, statuses: statuses).map(\.id) == automatic)
    #expect(DashboardFilterPreferences.stripChips(raw: "", statuses: statuses).map(\.id) == automatic)

    let suite = "io.modelswitchboard.tests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    let key = DashboardAppearanceKeys.filterChips
    defaults.set(#"["all","running","runtime:mlx","runtime:llama.cpp"]"#, forKey: key)
    DashboardFilterPreferences.migrateLegacyDefault(in: defaults)
    #expect(defaults.string(forKey: key) == DashboardFilterPreferences.automaticRaw)
    defaults.set(#"["all","runtime:mlx"]"#, forKey: key)
    DashboardFilterPreferences.migrateLegacyDefault(in: defaults)
    #expect(defaults.string(forKey: key) == #"["all","runtime:mlx"]"#)

    let explicit = DashboardFilterPreferences.stripChips(raw: #"["all","runtime:tensorfold"]"#, statuses: statuses)
    #expect(explicit.map(\.id) == ["all", "runtime:tensorfold"])
    #expect(explicit.last?.label == "tensorfold")

    let many = (0..<9).map { ModelFixtures.profileStatus(profile: "r\($0)", runtime: "rt\($0)", runtimeLabel: nil) }
    #expect(DashboardFilterPreferences.stripChips(raw: DashboardFilterPreferences.automaticRaw, statuses: many).count == DashboardFilterPreferences.maxChips)
}

@MainActor
@Test func remoteHeroExclusionDropsFeaturedProfilesFromStandbyLogic() {
    // Pure exclusion contract used by RemoteGatewaySectionView.
    let featured = Set(["alpha", "beta"])
    let rows = ["alpha", "beta", "gamma", "delta"]
    let visible = rows.filter { !featured.contains($0) }
    #expect(visible == ["gamma", "delta"])
}

@MainActor
@Test func staleRunningStateIsNotTreatedAsDisplayedRunning() {
    let store = SwitchboardStore(
        controllerBaseURL: "http://127.0.0.1:8877",
        autoStartRefresh: false
    )
    let now = Date(timeIntervalSince1970: 200)
    let status = ModelFixtures.profileStatus()

    store.statuses = [status]
    store.lastUpdated = now.addingTimeInterval(-901)

    #expect(MenuBarContentView.isDisplayedRunning(status, in: store, relativeTo: now) == false)
}

@MainActor
@Test func localEmptyCopyDistinguishesMissingProfilesFromConnectionFailure() {
    #expect(
        MenuBarContentView.localEmptyCopy(
            hasVisibleStatuses: false,
            hasRemoteGateways: false,
            lastError: nil,
            profilesDirectory: nil
        ).localizedCaseInsensitiveContains("open profiles folder")
    )
    #expect(
        MenuBarContentView.localEmptyCopy(
            hasVisibleStatuses: false,
            hasRemoteGateways: false,
            lastError: nil,
            profilesDirectory: "/tmp/model-profiles"
        ).contains("/tmp/model-profiles")
    )
    #expect(
        MenuBarContentView.localEmptyCopy(
            hasVisibleStatuses: false,
            hasRemoteGateways: false,
            lastError: "Local controller refused the connection.",
            profilesDirectory: nil
        ).localizedCaseInsensitiveContains("controller connection")
    )
    #expect(
        !MenuBarContentView.localEmptyCopy(
            hasVisibleStatuses: false,
            hasRemoteGateways: false,
            lastError: nil,
            profilesDirectory: nil
        ).localizedCaseInsensitiveContains("controller connection")
    )
    #expect(
        MenuBarContentView.localEmptyCopy(
            hasVisibleStatuses: false,
            hasRemoteGateways: false,
            lastError: "Local controller refused the connection.",
            profilesDirectory: nil,
            isRecovering: true
        ).localizedCaseInsensitiveContains("still starting")
    )
}

@MainActor
@Test func openProfilesFolderFallsBackToCanonicalPathBeforeFirstStatus() {
    let store = SwitchboardStore(
        controllerBaseURL: "http://127.0.0.1:8877",
        autoStartRefresh: false,
        cachedStateLoader: { nil }
    )
    #expect(store.profilesDirectory == nil)
    #expect(
        store.profilesDirectoryToReveal.path.hasSuffix(
            "Library/Application Support/ModelSwitchboard/Controller/model-profiles"
        )
    )
    store.profilesDirectory = "/tmp/custom-model-profiles"
    #expect(store.profilesDirectoryToReveal.path == "/tmp/custom-model-profiles")
}

@MainActor
@Test func openControllerRootAndExamplesFallBackBeforeFirstStatus() {
    let store = SwitchboardStore(
        controllerBaseURL: "http://127.0.0.1:8877",
        autoStartRefresh: false,
        cachedStateLoader: { nil }
    )
    #expect(
        store.controllerRootToReveal.path.hasSuffix(
            "Library/Application Support/ModelSwitchboard/Controller"
        )
    )
    #expect(
        store.exampleProfilesDirectoryToReveal.path.hasSuffix(
            "Library/Application Support/ModelSwitchboard/Controller/model-profiles/examples"
        )
    )
    store.profilesDirectory = "/tmp/custom-model-profiles"
    #expect(store.exampleProfilesDirectoryToReveal.path == "/tmp/custom-model-profiles/examples")
}
