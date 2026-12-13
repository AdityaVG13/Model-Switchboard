import Foundation
import Testing

@testable import ModelSwitchboardControllerCore

@Test func serviceReportsProfilesAndRunsLifecycleScripts() throws {
  try withFixtureRoot { fixture in
    let payload = try fixture.service.statusPayload()
    #expect(payload.statuses.count == 1)
    #expect(payload.statuses[0].profile == "test")
    #expect(payload.statuses[0].running == false)
    try fixture.service.start("test")
    try fixture.service.restart("test")
    try fixture.service.stop("test")
    try fixture.service.stopAll()
  }
}

@Test func doctorProducesNativeContract() throws {
  try withFixtureRoot { fixture in
    let report = try fixture.service.doctor.report()
    #expect(report.schemaVersion == "1")
    #expect(report.doctorContractVersion == "1.0")
    #expect(report.profiles.count == 1)
    #expect(report.controller.reachable)
  }
}

/// Doctor finding ids are the stable handle for a (profile, issue) pair; two
/// broken profiles must not collapse onto one literal id.
@Test func doctorFindingIDsNameTheirProfile() throws {
  let broken = "RUNTIME=llama.cpp\nREQUEST_MODEL=m\nHOST=127.0.0.1\nPORT=%d\n"
  try withFixtureRoot(profileBodies: [
    "alpha": String(format: broken, 18101), "beta": String(format: broken, 18102),
  ]) { fixture in
    let ids = (try fixture.service.doctor.report().findings ?? []).map(\.id)
      .filter { $0.hasPrefix("profile-") }
    #expect(ids.contains("profile-alpha-error-1"))
    #expect(ids.contains("profile-beta-error-1"))
    #expect(Set(ids).count == ids.count)
  }
}

/// A launcher profile's runtime label names the program it actually runs, so
/// the dashboard chip reads "tensorfold" instead of "Custom command". Wrappers
/// (env, exec, assignments) are seen through; a shell script or interpreter
/// hides the runner and falls back to "Custom". RUNTIME_LABEL always wins.
@Test func launcherRuntimeLabelResolvesToTheProgramItRuns() throws {
  func label(_ values: [String: String]) throws -> String {
    let base = ["REQUEST_MODEL": "m", "PORT": "8081", "RUNTIME": "custom"]
    return try ControllerProfile(name: "p", values: base.merging(values) { $1 }).runtimeSpec.label
  }
  #expect(
    try label([
      "START_COMMAND":
        "exec /usr/bin/env TF_LIMIT=12 TF_NO_LIVE=1 /Users/a/.local/bin/tensorfold serve /m --port 8081"
    ]) == "tensorfold")
  #expect(try label(["SERVER_BIN": "~/bin/zeta-serve", "START_COMMAND": "./run.sh"]) == "zeta-serve")
  #expect(try label(["START_COMMAND": "/data/launch/8070/launch.sh"]) == "Custom")
  #expect(try label(["START_COMMAND": "python3 -m my_server --port 1"]) == "Custom")
  #expect(
    try label(["START_COMMAND": "docker run --rm -it -p 8081:8081 -e A=1 ghcr.io/acme/zeta-serve:0.6 --port 8081"])
      == "zeta-serve")
  #expect(try label(["START_COMMAND": "tensorfold serve", "RUNTIME_LABEL": "TensorFold"]) == "TensorFold")
  #expect(try label(["RUNTIME": "llama.cpp", "RUNTIME_LABEL": "llama (brew)"]) == "llama (brew)")
  #expect(try label(["RUNTIME": "llama.cpp"]) == "llama.cpp")
}

/// The doctor asks launchd about `gui/<uid>/<label>`. A literal `\(getuid())`
/// in that target made every probe fail, so Settings always said "Launch agent
/// not running" even with the agent loaded.
@Test func launchAgentProbeTargetsTheUserDomain() {
  #expect(DoctorService.launchAgentServiceTarget(uid: 501) == "gui/501/io.modelswitchboard.controller")
}

/// Mirrors the launcher's `command -v`: a dangling symlink or non-executable
/// file earlier on PATH (a removed source build left in ~/.local/bin) must not
/// hide a working binary later on PATH.
@Test func executableLookupSkipsDanglingAndNonExecutableEntries() throws {
  let root = FileManager.default.temporaryDirectory
    .appendingPathComponent("which-\(UUID().uuidString)", isDirectory: true)
  defer { try? FileManager.default.removeItem(at: root) }
  let dangling = root.appendingPathComponent("dangling", isDirectory: true)
  let plain = root.appendingPathComponent("plain", isDirectory: true)
  let real = root.appendingPathComponent("real", isDirectory: true)
  for directory in [dangling, plain, real] {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
  }
  try FileManager.default.createSymbolicLink(
    atPath: dangling.appendingPathComponent("llama-server").path,
    withDestinationPath: root.appendingPathComponent("gone/llama-server").path)
  try "#!/bin/sh\n".write(
    to: plain.appendingPathComponent("llama-server"), atomically: true, encoding: .utf8)
  let binary = real.appendingPathComponent("llama-server")
  try "#!/bin/sh\n".write(to: binary, atomically: true, encoding: .utf8)
  try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: binary.path)

  let searchPath = [dangling.path, plain.path, real.path].joined(separator: ":")
  #expect(ProcessRunner.which("llama-server", searchPath: searchPath) == binary.path)
  #expect(ProcessRunner.which("llama-server", searchPath: dangling.path + ":" + plain.path) == nil)
  #expect(ProcessRunner.which("../real/llama-server", searchPath: dangling.path) == nil)
}

@Test func nativeDoctorFixesAndUndoesMissingProfilesDirectorySafely() throws {
  try withFixtureRoot(profileBodies: [:]) { fixture in
    try FileManager.default.removeItem(at: fixture.configuration.profilesDirectory)
    let preview = try fixture.service.doctor.applyFixes(dryRun: true, runID: "preview")
    #expect(preview["actions_taken"] as? Int == 1)
    #expect(!FileManager.default.fileExists(atPath: fixture.configuration.profilesDirectory.path))
    let applied = try fixture.service.doctor.applyFixes(dryRun: false, runID: "native-fix")
    #expect(applied["actions_taken"] as? Int == 1)
    #expect(FileManager.default.fileExists(atPath: fixture.configuration.profilesDirectory.path))
    let undone = try fixture.service.doctor.undo("native-fix")
    #expect((undone["undone"] as? [Any])?.count == 1)
    #expect(!FileManager.default.fileExists(atPath: fixture.configuration.profilesDirectory.path))
    #expect(throws: ControllerError.self) { try fixture.service.doctor.undo("../../unsafe") }
  }
}

@Test func benchmarkWorkerWritesNativeArtifactsForEmptyProfileSet() throws {
  try withFixtureRoot(profileBodies: [:]) { fixture in
    try fixture.service.benchmarks.runWorker(
      selectedNames: nil, suite: "quick", allowConcurrent: false, keepRunning: false
    )
    let latest = fixture.configuration.benchmarkResultsDirectory.appendingPathComponent(
      "latest.json")
    #expect(FileManager.default.fileExists(atPath: latest.path))
    let payload = try JSONSerialization.jsonObject(with: Data(contentsOf: latest)) as? [String: Any]
    #expect(payload?["suite"] as? String == "quick")
    #expect((payload?["benchmarks"] as? [Any])?.isEmpty == true)
  }
}

@Test func nonStreamingBenchmarkSeparatesResponseTimeFromFirstToken() throws {
  try withFixtureRoot { fixture in
    let benchmark = fixture.service.benchmarks
    let prompt = try #require(benchmark.promptCases(suite: "context").first)
    let response = ProcessResult(status: 0, stdout: #"{"usage":{"completion_tokens":10}}"#, stderr: "")
    let sample = benchmark.decodeBenchmark(prompt: prompt, result: response, elapsedMS: 250)
    #expect(sample["ttft_ms"] is NSNull)
    #expect(sample["total_ms"] as? Double == 250)

    let saved: [String: Any] = ["averages": ["ttft_ms": 250.0], "results": [sample]]
    let row = benchmark.latestRow(saved)
    let wire = try JSONSerialization.jsonObject(with: JSONEncoder().encode(row)) as? [String: Any]
    #expect(wire?["ttft_ms"] == nil)
    #expect(wire?["total_ms"] as? Double == 250)
    let cases = wire?["prefill_cases"] as? [[String: Any]]
    #expect(cases?.first?["total_ms"] as? Double == 250)
  }
}

@Test func benchmarkLeavesAnAlreadyReadyEndpointAloneWithoutAnOwnedPID() throws {
  try withFixtureRoot(profileBodies: [:]) { fixture in
    let configuration = try ControllerConfiguration(root: fixture.configuration.root, port: 0)
    let service = fixture.service
    let server = ControllerHTTPServer(
      configuration: configuration, router: ControllerRouter(service: service, authToken: nil))
    try server.start()
    defer { server.stop() }
    for _ in 0..<30 {
      if let port = server.listener?.port?.rawValue, port != 0 { break }
      Thread.sleep(forTimeInterval: 0.05)
    }
    let port = try #require(server.listener?.port?.rawValue)
    try #require(port != 0)
    let stopped = fixture.temporary.appendingPathComponent("stop-command-ran")
    try """
    REQUEST_MODEL=external-model
    PORT=\(port)
    HEALTHCHECK_MODE=http-200
    HEALTHCHECK_URL=http://127.0.0.1:\(port)/api/benchmark/status
    STOP_COMMAND=touch '\(stopped.path)'
    STOP_COMMAND_ONLY=1
    """.write(
      to: fixture.configuration.profilesDirectory.appendingPathComponent("external.env"),
      atomically: true, encoding: .utf8)
    let profile = try service.profiles.profile(named: "external")
    try #require(service.status(for: profile).lifecycle == .readyUnowned)
    _ = try service.benchmarks.runProfile(
      name: profile.name, profile: profile, prompts: [], allowConcurrent: false, keepRunning: false)
    #expect(!FileManager.default.fileExists(atPath: stopped.path))
  }
}

@Test func nativeHTTPServerPassesRealServiceE2E() throws {
  try withFixtureRoot { fixture in
    let port = UInt16.random(in: 20_000...50_000)
    let token = "native-controller-token-000000000001"
    let configuration = try ControllerConfiguration(
      root: fixture.configuration.root,
      port: port,
      authToken: token
    )
    let service = ControllerService(
      configuration: configuration,
      statusCacheURL: fixture.temporary.appendingPathComponent("controller-status.json")
    )
    let server = ControllerHTTPServer(
      configuration: configuration,
      router: ControllerRouter(service: service, authToken: token)
    )
    try server.start()
    defer { server.stop() }
    let url = "http://127.0.0.1:\(port)/api/status"
    var unauthorized: ProcessResult?
    for _ in 0..<30 {
      unauthorized = try ProcessRunner.run(
        "/usr/bin/curl", ["--silent", "--output", "/dev/null", "--write-out", "%{http_code}", url],
        check: false
      )
      if unauthorized?.stdout == "401" { break }
      Thread.sleep(forTimeInterval: 0.05)
    }
    #expect(unauthorized?.stdout == "401")
    let authorized = try ProcessRunner.run(
      "/usr/bin/curl", ["--fail", "--silent", "--header", "Authorization: Bearer \(token)", url]
    )
    let payload =
      try JSONSerialization.jsonObject(with: Data(authorized.stdout.utf8)) as? [String: Any]
    #expect((payload?["statuses"] as? [Any])?.count == 1)
  }
}

@Test func setProfilesDirectoryPersistsAndHotReloads() throws {
  try withFixtureRoot { fixture in
    let next = fixture.temporary.appendingPathComponent("alt-profiles", isDirectory: true)
    let response = try fixture.service.setProfilesDirectory(next.path)
    #expect(response.error == nil)
    #expect(response.profilesDirectory == next.path)
    #expect(fixture.service.configuration.profilesDirectory.path == next.path)
    #expect(FileManager.default.fileExists(atPath: next.path))

    let configURL = fixture.configuration.root.appendingPathComponent("config.json")
    let object = try JSONSerialization.jsonObject(with: Data(contentsOf: configURL)) as? [String: Any]
    #expect(object?["profiles_dir"] as? String == next.path)

    // Empty profiles folder still loads (no profiles yet).
    let payload = try fixture.service.statusPayload()
    #expect(payload.profilesDirectory == next.path)
    #expect(payload.statuses.isEmpty)
  }
}


