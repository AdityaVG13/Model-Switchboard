# Model Switchboard setup and reference

Use this guide to set up the Mac app, connect remote hosts, and configure model profiles. The in-app **Help** panel covers the first launch.

## Contents

- [First launch](#first-launch)
- [Profiles and readiness](#profiles-and-readiness)
- [Controller API contract](#controller-api-contract)
- [Remote gateways](#remote-gateways)
- [Benchmark artifacts](#benchmark-artifacts)
- [Build from source](#build-from-source)
- [Release pipeline](#release-pipeline)
- [Raycast and power users](#raycast-and-power-users)
- [Troubleshooting](#troubleshooting)

## First launch

1. Download the DMG from [Releases](https://github.com/AdityaVG13/Model-Switchboard/releases), drag the app into Applications, and open it. The app includes the local controller and registers it as a login item. No separate checkout or controller install is required.
2. Put one `.env` or `.json` file per model under `~/Library/Application Support/ModelSwitchboard/Controller/model-profiles`. Copy a template from `examples/` and fill in the binary and model paths for your Mac. Files left in `examples/` are not loaded as profiles.
3. Refresh the panel and select **Activate**. To connect another host, open **Settings → Remote Gateways** and paste its pairing code or install the agent over SSH.

The app talks to the controller over HTTP. Model weights and inference servers belong to the runtimes; Model Switchboard does not bundle an inference engine. The desktop widget uses the local controller state, not remote gateways.

## Profiles and readiness

| Setup | Default profile directory |
|---|---|
| Installed Mac app | `~/Library/Application Support/ModelSwitchboard/Controller/model-profiles` |
| Standalone Swift controller | `<controller-root>/model-profiles` |
| Remote agent | `~/model-profiles` on the remote host |

Use the profile folder setting to choose a different directory. See the [standalone controller guide](Controller/README.md) and [remote agent guide](RemoteAgent/README.md) for command-line setup.

Both `.env` and JSON are supported. `.env` files are parsed as data, not sourced as shell scripts. Pick JSON when you need to write `SERVER_ARGS_JSON` as an array. Only explicit action values such as `START_COMMAND` and `STOP_COMMAND` run as commands.

Choose the profile style based on who owns the server:

- **Adapter:** The controller builds the command from runtime, binary, and model fields. See the [runtime matrix](Controller/RUNTIME_SUPPORT.md).
- **Command:** Set `START_COMMAND` and, if needed, `STOP_COMMAND` for a custom launcher. To use a binary without shell splitting, set `SERVER_BIN` and `SERVER_ARGS_JSON` instead.
- **External:** Set `LAUNCH_MODE=external` and `BASE_URL` to monitor a server started elsewhere. The endpoint is not a managed launch.

Use distinct endpoints for managed profiles. Profiles with conflicting endpoints cannot be activated safely. Set `RUNTIME_LABEL` for a custom runtime name, or use the dashboard filter settings to rename or group runtime chips.

The controller distinguishes a running process from a ready endpoint:

| `HEALTHCHECK_MODE` | Readiness rule |
|---|---|
| `openai-models` (default) | Probe `<BASE_URL>/models` and match the expected model ID. Set `HEALTHCHECK_URL` or `MODEL_LIST_URL` to override the URL. |
| `http-200` | Check for a successful HTTP response without comparing model IDs. Point `HEALTHCHECK_URL` at an endpoint that only succeeds when the server is ready. |
| `disabled` | Skip the probe. A running process does not prove that requests will work. |

`REQUEST_MODEL` is the ID sent in inference requests. Set `SERVER_MODEL_ID` when the ID returned by the model list differs. Health probes target loopback by default. For an external endpoint on another host, set `ALLOW_REMOTE_HEALTHCHECK=1` in the controller or agent environment only if you trust the profiles and endpoints it will probe.

For launch examples, adapter fields, runtime tags, and stop behavior, see [runtime support](Controller/RUNTIME_SUPPORT.md).

## Controller API contract

The app defaults to `http://127.0.0.1:8877`. A compatible backend must support the response shapes for the routes the app uses. The Swift types live under [ModelSwitchboardCore/Models](Sources/ModelSwitchboardCore/Models/); the [local route handlers](Sources/ModelSwitchboardControllerCore/ControllerRouter.swift) define the native API.

| Method | Path | Purpose |
|---|---|---|
| `GET` | `/api/status` | Profile status, readiness, and benchmark snapshot |
| `GET` | `/api/doctor` | Profile and controller diagnostics |
| `GET` | `/api/integrations` | Optional integration metadata |
| `GET` | `/api/benchmark/status` | Benchmark state and latest report summary |
| `POST` | `/api/start` | Start the selected profile |
| `POST` | `/api/stop` | Stop the selected profile |
| `POST` | `/api/restart` | Restart the selected profile |
| `POST` | `/api/switch` | Activate the selected profile and stop other managed profiles on that host |
| `POST` | `/api/stop-all` | Stop managed profiles on that host |
| `POST` | `/api/config/profiles-dir` | Set the profiles directory |
| `POST` | `/api/integrations/run` | Run an optional local integration |
| `POST` | `/api/benchmark/start` | Start a benchmark |

The profile actions take `{"profile":"name"}`. The profiles directory action takes `{"profiles_dir":"/path/to/profiles"}`. When a token is configured, send it as `Authorization: Bearer <token>`.

The remote agent adds `GET /api/ports` and `GET /api/host/metrics`. It reports no supported integrations. See the [remote agent guide](RemoteAgent/README.md#contract) for details.

## Remote gateways

In **Settings → Remote Gateways**, paste a `modelswitchboard-gateway://` pairing code or enter the SSH destination and select **Install Agent on Host**. The app pushes the bundled Python modules over SSH. The host does not need to download them. **Update** pushes the bundled version while preserving the agent's existing bind, port, and token settings.

- **SSH tunnel:** The agent listens on remote loopback. The app uses your SSH keys and forwards the controller and available model ports. Trust the SSH host key from Terminal first; the app does not prompt for SSH passwords.
- **Tailscale direct:** Start the agent with `--tailscale` and paste the direct pairing code and bearer token. Models must listen on an address the Mac can reach; a direct gateway does not forward remote loopback.
- **Trusted LAN:** Configure the agent with `--unsafe-bind` and a bearer token of at least 16 bytes. Use this only on a trusted network. The app stores per-gateway tokens in macOS Keychain.

The menu-bar count and **Stop Everything** cover the local and enabled remote gateways. A remote benchmark runs on its own host. See the [agent guide](RemoteAgent/README.md) for install commands, pairing details, health checks, and discovery.

## Benchmark artifacts

Each host keeps its latest result in `latest.json` and `latest.md`. A new run replaces the previous result.

| Host | Directory |
|---|---|
| Installed Mac app | `~/Library/Application Support/ModelSwitchboard/Controller/benchmark-results` |
| Standalone Swift controller | `<controller-root>/benchmark-results` |
| Remote agent | `<agent-root>/run/benchmarks` (default root: `~/.local/share/model-switchboard-agent`) |

The **Benchmarks** panel reads report summaries through the controller API. **Export CSV** exports the selected report. Benchmarks are non-streaming and report full-response latency as `total_ms`. They do not measure time to first token, so `ttft_ms` is unset. Context cases are estimated prompt sizes, not measured token counts. The native controller uses 1k, 4k, and 8k labels; the remote agent uses 1k and 4k labels. Compare benchmark numbers only across runs with comparable prompts, output limits, and runtime settings.

## Build from source

The app targets macOS 14 or later. Use Xcode with Swift 6 and install XcodeGen. The full test suite also needs Python 3.10 or later to run the remote agent tests that start it from Swift.

```bash
swift test
python3 -m unittest discover -s RemoteAgent/tests
./Scripts/check-cycles
./Scripts/run-dev.sh    # Launch a debug build
./Scripts/build-app.sh  # dist/Model Switchboard.app
./Scripts/build-dmg.sh  # dist/Model-Switchboard-<version>.dmg
```

The build regenerates `ModelSwitchboard.xcodeproj` from `project.yml`. Edit `project.yml`, not the generated project. Local builds prefer an Apple Development signing identity when available. Set `LOCAL_CODESIGN_IDENTITY` to override the identity; `-` requests ad hoc signing.

Install from a checkout with `./Scripts/install.sh`. Use `--skip-open` to install without opening the app, or `--verify` to run installed-app checks. Run `./Scripts/install.sh --help` for the full list of options. The default destination is `~/Applications`; the CLI installs to `~/.local/bin` unless disabled.

## Release pipeline

Public distribution uses one Developer ID-signed, notarized DMG. Use the repository's DSR gates for release verification. To check release metadata and privacy without running tests or building the app, run `MSW_PREFLIGHT_SKIP_TESTS=1 MSW_PREFLIGHT_SKIP_BUILDS=1 ./Scripts/release-preflight.sh`.

Versioning uses `VERSION`, `project.yml`, the README badge, and the entry for that version in `CHANGELOG.md`. Use `./Scripts/bump-version` to prepare a new version, then review the bundled agent version and next-release notes before publishing. See [the release workflow](.github/workflows/release.yml) for the signing secret names and artifact steps. It is configured to publish on `v*` tags or pushes to `main` that change `VERSION`, so neither should be pushed while a release is still under review.

## Raycast and power users

The installed app appears in Spotlight and Raycast as **Model Switchboard**. To run controller actions without opening the menu, use `model-switchboardctl` or add the [Raycast Script Commands](Integrations/Raycast/README.md).

```bash
model-switchboardctl capabilities
model-switchboardctl robot-docs guide
model-switchboardctl triage
model-switchboardctl doctor --json
```

Use `--dry-run` or `--plan` to inspect lifecycle actions before executing them. `MODEL_SWITCHBOARD_URL` overrides the CLI controller endpoint.

## Troubleshooting

### The controller does not connect

Enable Model Switchboard in **System Settings → General → Login Items & Extensions**, then quit and reopen the app. If port `8877` is taken and your controller listens elsewhere, update the controller URL in the app settings.

### A running profile stays on Warming

Check the configured `HEALTHCHECK_MODE`, URL, and expected model ID. For `openai-models`, request the model list on the machine where the server runs. Compare its IDs with `SERVER_MODEL_ID` and `REQUEST_MODEL`. A successful generic `/health` response does not establish model identity. Use `http-200` only when the runtime provides a reliable readiness URL and you do not need an identity check.

### Activate leaves a manually started server running

Model Switchboard stops managed profiles. Stop an unrelated server with the tool that started it. A listening port alone does not establish ownership.

### The Benchmarks panel is empty

Check that the profile is ready, then run a benchmark on its host. Live serving rates come from optional runtime telemetry, not from the benchmark report. A runtime can be ready and still show no live rate.

### The widget is missing

Install and open the containing app at least once. Widget registration may fail on ad hoc builds; use the signed release DMG if the widget is absent from the gallery. The widget shows only local models.

### Installed-app verification cannot automate the UI

Use `MSW_VERIFY_UI=0 ./Scripts/verify-installed-app.sh` to run the non-UI checks. The normal verification mode requires permission to drive the UI.
