import Testing
import ModelSwitchboardTestSupport
@testable import ModelSwitchboardCore

@Test func profileRuntimeCountsCountRunningAndReadyProfiles() {
    let counts = ProfileRuntimeCounts(statuses: [
        ModelFixtures.profileStatus(profile: "a", running: true, ready: true),
        ModelFixtures.profileStatus(profile: "b", running: true, ready: false),
        ModelFixtures.profileStatus(profile: "c", running: false, ready: true),
    ])

    #expect(counts.total == 3)
    #expect(counts.running == 2)
    #expect(counts.ready == 2)
}

@Test func durationFormattingRendersCompactCountdown() {
    #expect(DurationFormatting.compactCountdown(remaining: 0) == nil)
    #expect(DurationFormatting.compactCountdown(remaining: 45) == "45s")
    #expect(DurationFormatting.compactCountdown(remaining: 125) == "2m 5s")
}

@Test(arguments: [
    (visibilityProfile("port-8027", ready: false), true),
    (visibilityProfile("port-8000", origin: .claim), true),
    (visibilityProfile("port-9000", origin: .discovery), false),
    (visibilityProfile("discovered-9000", origin: .discovery), false),
    (visibilityProfile("odd-name", origin: .discovery), false),
    (visibilityProfile("listener", origin: .listening), false),
    (visibilityProfile("port-like-but-real", origin: .profile, running: false, ready: false), true),
    (visibilityProfile("stale-flat", origin: .profile, missing: true), false),
    (visibilityProfile("port-8027", origin: .claim, missing: true), true),
])
func profileRuntimeCountsFollowBoardVisibility(status: ModelProfileStatus, included: Bool) {
    let counts = ProfileRuntimeCounts(statuses: [status])
    #expect(counts.total == (included ? 1 : 0))
    #expect(counts.running == (included && status.running ? 1 : 0))
    #expect(counts.ready == (included && status.ready ? 1 : 0))
}

private func visibilityProfile(
    _ name: String, origin: ModelProfileStatus.Origin = .unknown,
    running: Bool = true, ready: Bool = true, missing: Bool = false
) -> ModelProfileStatus {
    ModelFixtures.profileStatus(
        profile: name, running: running && !missing, ready: ready && !missing,
        origin: origin, missingArtifacts: missing ? ["/missing/model.gguf"] : []
    )
}
