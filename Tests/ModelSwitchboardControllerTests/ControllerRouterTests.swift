import Foundation
import ModelSwitchboardCore
import Testing

@testable import ModelSwitchboardControllerCore

@Test func httpRequestNormalizesMethodHeadersAndEmptyPath() {
  let request = ControllerHTTPRequest(
    method: "get",
    target: "/api/status?cache=false",
    headers: ["Authorization": "Bearer x"]
  )
  #expect(request.method == "GET")
  #expect(request.path == "/api/status")
  #expect(request.headers["authorization"] == "Bearer x")
  #expect(ControllerHTTPRequest(method: "GET", target: "").path == "/")
}

@Test func routerImplementsReadAPIContract() throws {
  try withFixtureRoot { fixture in
    let router = ControllerRouter(service: fixture.service, authToken: nil)
    let status = router.handle(.init(method: "GET", target: "/api/status?cache=false"))
    #expect(status.status == 200)
    let payload = try JSONSerialization.jsonObject(with: status.body) as? [String: Any]
    #expect((payload?["statuses"] as? [Any])?.count == 1)
    #expect(payload?["benchmark"] is [String: Any])
    #expect(payload?["integrations"] is [Any])
    #expect(payload?["profiles_dir"] as? String == fixture.configuration.profilesDirectory.path)
    #expect(payload?["controller_root"] as? String == fixture.configuration.root.path)
    let cached = ControllerStatusCache.load(
      from: fixture.temporary.appendingPathComponent("controller-status.json"))
    // L13: the cache is an envelope - statuses live under `payload`.
    #expect(cached?.payload.statuses.count == 1)

    let integrations = router.handle(.init(method: "GET", target: "/api/integrations"))
    #expect(integrations.status == 200)
    let integrationPayload = try JSONSerialization.jsonObject(with: integrations.body) as? [String: Any]
    #expect(integrationPayload?["integrations"] is [Any])
    #expect(integrationPayload?["profiles_dir"] as? String == fixture.configuration.profilesDirectory.path)
    #expect(integrationPayload?["controller_root"] as? String == fixture.configuration.root.path)
  }
}

@Test(arguments: ["/", "/api/missing"])
func routerRejectsUnknownReads(path: String) throws {
  try withFixtureRoot { fixture in
    let router = ControllerRouter(service: fixture.service, authToken: nil)
    let response = router.handle(.init(method: "GET", target: path))
    #expect(response.status == 404)
    #expect(errorCode(response) == "not_found")
  }
}

@Test func routerEnforcesBearerAuthentication() throws {
  try withFixtureRoot { fixture in
    let token = "conformance-token-0000000000000001"
    let router = ControllerRouter(service: fixture.service, authToken: token)
    let denied = router.handle(.init(method: "GET", target: "/api/status"))
    #expect(denied.status == 401)
    #expect(errorCode(denied) == "unauthorized")
    let accepted = router.handle(
      .init(
        method: "GET", target: "/api/status", headers: ["Authorization": "Bearer \(token)"]
      ))
    #expect(accepted.status == 200)
  }
}

@Test func routerValidatesMutatingRequestsAndMapsErrors() throws {
  try withFixtureRoot { fixture in
    let router = ControllerRouter(service: fixture.service, authToken: nil)
    let missingField = router.handle(jsonRequest(path: "/api/start", object: [:]))
    #expect(missingField.status == 400)
    #expect(errorCode(missingField) == "usage_error")

    let malformed = router.handle(
      .init(method: "POST", target: "/api/stop-all", body: Data("{".utf8)))
    #expect(malformed.status == 400)
    #expect(errorCode(malformed) == "invalid_json")

    let unknown = router.handle(
      jsonRequest(path: "/api/start", object: ["profile": "missing-profile"]))
    #expect(unknown.status == 404)
    #expect(errorCode(unknown) == "profile_not_found")

    let started = router.handle(jsonRequest(path: "/api/start", object: ["profile": "test"]))
    #expect(started.status == 200)
    let startedPayload = try JSONSerialization.jsonObject(with: started.body) as? [String: Any]
    #expect(startedPayload?["error"] as? String == nil)
  }
}

@Test func routerMapsEndpointConflicts() throws {
  try withFixtureRoot(profileBodies: [
    "alpha": fixtureProfile(port: 9001), "beta": fixtureProfile(port: 9001),
  ]) { fixture in
    let router = ControllerRouter(service: fixture.service, authToken: nil)
    let response = router.handle(jsonRequest(path: "/api/switch", object: ["profile": "alpha"]))
    #expect(response.status == 409)
    #expect(errorCode(response) == "profile_conflict")
  }
}

@Test func routerRunsNativeIntegrationAndBenchmarkActions() throws {
  let droidProfile = fixtureProfile() + "\nSYNC_TO_DROID=1\n"
  try withFixtureRoot(profileBodies: ["test": droidProfile]) { fixture in
    let settings = fixture.temporary.appendingPathComponent("settings.json")
    try "{}\n".write(to: settings, atomically: true, encoding: .utf8)
    let service = ControllerService(
      configuration: fixture.configuration,
      controllerExecutableURL: URL(fileURLWithPath: "/usr/bin/true"),
      droidSettingsURL: settings,
      statusCacheURL: fixture.temporary.appendingPathComponent("controller-status.json")
    )
    let router = ControllerRouter(service: service, authToken: nil)
    let integration = router.handle(
      jsonRequest(
        path: "/api/integrations/run", object: ["integration": "droid"]
      ))
    #expect(integration.status == 200)
    let settingsPayload =
      try JSONSerialization.jsonObject(with: Data(contentsOf: settings)) as? [String: Any]
    #expect((settingsPayload?["customModels"] as? [Any])?.count == 1)

    let benchmark = router.handle(
      jsonRequest(
        path: "/api/benchmark/start",
        object: ["profiles": ["test"], "suite": "quick", "allow_concurrent": true]
      ))
    #expect(benchmark.status == 200)
    let payload = try JSONSerialization.jsonObject(with: benchmark.body) as? [String: Any]
    #expect(payload?["error"] as? String == nil)
    let benchmarkStatus = payload?["benchmark"] as? [String: Any]
    #expect((benchmarkStatus?["log_path"] as? String)?.hasSuffix("benchmark.log") == true)
  }
}

@Test(arguments: [
  ("nope", 400, "invalid_content_length"),
  ("65537", 413, "payload_too_large"),
])
func httpParserRejectsInvalidContentLength(length: String, expectedStatus: Int, expectedCode: String) {
  let request = Data("POST /api/stop-all HTTP/1.1\r\nContent-Length: \(length)\r\n\r\n".utf8)
  guard case .error(let status, let code, _) = HTTPParser.parse(request) else {
    Issue.record("expected \(expectedCode) for Content-Length: \(length)")
    return
  }
  #expect(status == expectedStatus)
  #expect(code == expectedCode)
}

private func jsonRequest(path: String, object: [String: Any]) -> ControllerHTTPRequest {
  ControllerHTTPRequest(
    method: "POST", target: path, headers: ["Content-Type": "application/json"],
    body: try! JSONSerialization.data(withJSONObject: object)
  )
}

private func errorCode(_ response: ControllerHTTPResponse) -> String? {
  ((try? JSONSerialization.jsonObject(with: response.body)) as? [String: Any])?["error"] as? String
}

@Test func routerSetsProfilesDirectory() throws {
  try withFixtureRoot { fixture in
    let router = ControllerRouter(service: fixture.service, authToken: nil)
    let next = fixture.temporary.appendingPathComponent("router-profiles", isDirectory: true)
    let response = router.handle(
      jsonRequest(path: "/api/config/profiles-dir", object: ["profiles_dir": next.path]))
    #expect(response.status == 200)
    let payload = try JSONSerialization.jsonObject(with: response.body) as? [String: Any]
    #expect(payload?["error"] as? String == nil)
    #expect(payload?["profiles_dir"] as? String == next.path)
    #expect(fixture.service.configuration.profilesDirectory.path == next.path)

    let missing = router.handle(jsonRequest(path: "/api/config/profiles-dir", object: [:]))
    #expect(missing.status == 400)
  }
}


