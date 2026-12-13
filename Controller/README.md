# Model Switchboard controller

The local controller is a Swift service. [Controller core](../Sources/ModelSwitchboardControllerCore/) owns the HTTP API, profile status, and lifecycle. [The controller executable](../Sources/ModelSwitchboardController/) exposes the same service from the command line. See the [API reference](../SETUP.md#controller-api-contract) for routes.

## Runtime assets

- `start-model-mac.sh` launches profile-backed model servers.
- `stop-all-models.sh` safely stops tracked model processes.
- `model-profiles/examples/` contains templates. Copy a template into the active profiles directory before editing it.
- `swiftbar/local-models.15s.sh` exposes the same controller through SwiftBar.

The Swift controller owns profile parsing, status and health probes, lifecycle serialization, authentication, doctor diagnostics, Factory Droid sync, benchmark orchestration, status caching, and the `/api/*` HTTP service.

## Native CLI

Build once:

```bash
swift build -c release --product ModelSwitchboardController
```

Run against this controller root:

```bash
CONTROLLER="$(swift build -c release --show-bin-path)/ModelSwitchboardController"
$CONTROLLER triage --root Controller
$CONTROLLER capabilities --root Controller
$CONTROLLER status --root Controller
$CONTROLLER start <profile> --root Controller
$CONTROLLER stop <profile> --root Controller
$CONTROLLER restart <profile> --root Controller
$CONTROLLER switch <profile> --root Controller
$CONTROLLER stop-all --root Controller
$CONTROLLER doctor --root Controller
$CONTROLLER doctor health --root Controller
$CONTROLLER doctor --fix --dry-run --root Controller
$CONTROLLER benchmark --suite quick --root Controller
$CONTROLLER serve --root Controller
```

## Installation

Distributed app builds embed the signed controller binary, runtime assets, and LaunchAgent property list. The app registers the agent with `SMAppService` and seeds runtime assets under:

```text
~/Library/Application Support/ModelSwitchboard/Controller
```

Source checkouts can install the same native service directly:

```bash
./Controller/install-model-switchboard-controller.sh
```

The native controller and this test target do not need Python. The separate `RemoteAgentConformanceTests` suite starts the real agent and needs Python 3.10 or later.

## Tests

```bash
swift test --filter ModelSwitchboardControllerTests
```

The suite covers profile parsing, endpoint conflicts, lifecycle actions, authentication, status, doctor, integrations, and benchmarks. The [loopback test](tests/e2e/README.md) exercises the real HTTP listener. [Parser fixtures](tests/fuzz/README.md) cover malformed and shell-like input.
