# Changelog

All notable changes to this project are documented in this file.

## [Unreleased]

### Fixed

- SSH agent push no longer quits the menu-bar app when remote ssh dies mid-push. Install and Update show the SSH error instead.
- Force Update no longer blanks live model rows before the agent push; a failed push keeps the last board.
- Host storage chips use TB once the disk is a terabyte or more.
- CPU% no longer stays `--` for a full poll after the menu opens.
- Local (non-release) builds sign with an Apple Development identity so Keychain and Login Items survive rebuilds. `install.sh` kickstarts a stale controller LaunchAgent onto the new binary.
- Doctor finding IDs interpolate the profile name. A running SMAppService controller job counts as installed.

### Changed

- Dashboard filters are built from the runtimes actually in use. Chips are named after the launcher program; Settings can rename a chip and merge two runners under one name. `RUNTIME_LABEL=` names a profile everywhere, including remote gateways.
- Remote agent 2.1.0: `--upgrade` keeps the installed bind/port/token; unnamed launch folders take their runtime from the program they `exec`.

## [2.1.0] - 2026-09-26

### Added

- Weekly GitHub release check: when a newer tag exists, the panel header swaps the version label for an "Update x.y.z" link to the release download. Advisory only - offline, rate-limited, and dev builds stay silent.

### Changed

- **One unified app.** The Base/Plus split is gone: a single Model Switchboard ships benchmarks, integrations, utilization badges, and reopen-last to everyone. Base installs update in place and gain every feature; Plus users install once and their remote gateways plus any custom controller endpoint import on first launch (profiles, benchmarks, controller data, and keychain tokens already live in shared locations). One DMG, one widget, no `APP_VARIANT`. Note: Plus widgets must be re-added - the widget kind and extension ID changed.

### Fixed

- Remote gateway Retry no longer blanks the dashboard or tears down a live SSH tunnel, and failed refreshes keep the last error and ready-count on screen instead of flashing the menu bar every poll.
- Ready/total fraction slashes (menu bar label, panel header, gateway chips, widget) no longer sag below the digit baseline; each is centered on the digit ink.

## [2.0.0] - 2026-09-16

### Added

- **Remote gateways** in Base/Plus: named sections for launching, monitoring, and stopping other hosts; ready-count and Stop Everything aggregate them.
- Stdlib-only Python agent (`RemoteAgent/`) implementing the controller contract, with vLLM/llama.cpp/SGLang/TGI templates, `START_COMMAND`, and cross-implementation `ControllerClient` conformance coverage.
- Settings-driven SSH deployment without remote downloads; `modelswitchboard-gateway://` pairing via `link`; `curl | bash` fallback.
- App-managed SSH tunnels using the user's own keys (`BatchMode`), with jittered reconnect backoff, classified failure messages, and automatic same-port forwarding of running models' endpoints.
- Tailscale `--tailscale` tailnet-only binds and `mode=direct` MagicDNS pairing without tunnels.
- Per-gateway bearer tokens in the keychain; non-loopback agent binds outside a tailnet require `--unsafe-bind` plus a ≥16-byte token, mirroring the local controller.
- Profile discovery: remote default `~/model-profiles/`; `link` scans `$HOME` for `.env`/`.json`, confirms/pastes and persists a path (`--profiles-dir` / `MODEL_SWITCHBOARD_PROFILES_DIR`); matching Mac `--profiles-dir` + `config.json` support.
- Each remote shows a separate **Update** control (dashboard, Remote Hosts, and Settings). It pushes the bundled agent over SSH and refreshes models. The DIRECT/SSH chip is status only. Settings empty state accepts a pairing paste for any host.
- Screen-share privacy: a "Hide hosts and addresses" toggle in Settings → Remote Gateways masks hostnames, tailnet names, IPs, SSH destinations, and the host part of endpoint URLs across the dashboard, Remote Hosts panel, and Settings (ports, paths, model names, and metrics stay visible; endpoint copy keeps working). For demos, streams, and shared screens.
- sparkDash-derived host visibility for every remote gateway (bundled agent 2.0.0): uptime on the gateway header, storage and network rate readouts, tailnet self-health (online state, backend state, warning reasons - catches the "healthy on LAN but off-tailnet" blind spot), and GPU process names next to running models.
- Live LLM serving rates on model rows and the Remote Hosts panel: decode/prefill tok/s from llama.cpp `/slots`, vLLM Prometheus `/metrics`, and sglang `/server_info` counters, diffed over time so idle reads 0; plus KV-cache usage and request queue depth for vLLM. Loopback-only unless `ALLOW_REMOTE_HEALTHCHECK`, same SSRF posture as health probes; every probe failure degrades to a hidden label, never an error.

### Changed

- App and bundled remote-agent version is 2.0.0 so existing 1.x agents show Update.

### Fixed

- `/api/status` no longer 500s when a numeric uid dir such as `/run/user/126` looks like a port-claim folder: unreadable `flags.env` is skipped instead of crashing the scan, OS runtime mounts (`/run`, `/proc`, …) are not admitted as scan roots, `is_dir()` permission errors on hinted cmdlines are treated as absent, and MODEL_* existence checks use the same OSError-safe helpers.
- Dashboard, widget, and host-metrics chips share one user-facing error mapper, so none of them paint raw `{"error":"internal_error",...}` JSON; local 500/DNS copy names the local controller instead of a remote agent or Tailscale; sticky LaunchAgent/SSH bootstrap diagnostics keep the 3s recovering cadence instead of dropping to idle 10-minute polling.
- Reopen Last Active, Stop All verification, auto-benchmark, loopback probes, SSH forwards, and the widget list all use the same board-visible set (stale names and hidden discovery listeners are not started, waited on, or shown as ready).
- SSH Update no longer treats remote file `Permission denied` as BatchMode auth failure, GUI ssh inherits the login `SSH_AUTH_SOCK`, generic SSH copy no longer says "tunnel" for a deploy file-copy step, and a bare "timeout" in ssh stderr is no longer classified as a connection timeout.
- Local controller `operationFailed` responses no longer leak command stderr into the HTTP `message` field.
- Gateway Update via `bash -s` no longer installs leftover `$HOME/agent_core.py` over the just-pushed modules, no longer hangs on a post-install `link` HOME scan, waits until the agent answers (HTTP 200/401) after systemd restart, best-effort enables lingering so the unit survives logout/reboot, and does not paint Update as done when refresh still fails.
- Local controller profile scan treats an unreadable profiles directory as empty instead of 500ing `/api/status`.
- Remote `start`/`restart`/`activate` of a `discovered-N` name no longer aliases onto a port-N launch claim; SwiftBar and Stop Everything ignore the same hidden discovery rows; Settings/Update no longer dump raw `localizedDescription` for non-deploy errors; LaunchAgent profile migration treats an unlistable folder as empty.
- First-run empty board no longer says "check the controller connection" when the embedded controller is up and there are simply no profiles yet; Open Profiles Folder falls back to the Application Support path instead of doing nothing before the first status payload; Help and Settings use that path instead of a remote `~/model-profiles` placeholder.
- Open Controller Root and Open Example Profiles no longer no-op before the controller folder exists; Open Profiles Folder seeds bundled `examples/` when bootstrap has not copied them yet; Help always offers Open Example Profiles instead of "controller root is not available yet".
- `model-switchboardctl` finds the controller in `/Applications` as well as `~/Applications`, prefers the unified app when a legacy Plus copy is also installed, opens the unified app (falling back to Plus), and `profiles-dir` / `open-profiles` / `controller-root` fall back to Application Support when the controller is not answering yet. `capabilities` lists `open-app`, `open-profiles`, and `robot-docs`. The native controller `capabilities` contract matches the commands it actually accepts.
- LaunchAgent registration is no longer one-shot per process: after Login Items approval, opening the menu (or a recovering refresh) re-checks the agent, waits if macOS has enabled it, and drops the sticky diagnostic instead of requiring Quit and reopen. Registration and Login Items failures use a stable Settings sentence instead of Apple's `localizedDescription`.
- After a Mac crash/reboot, DIRECT Tailscale gateways and the local controller no longer sit on `DIRECT · ERROR` / connection-refused until Force Update: DNS and connection-refused failures retry every 3s (not the idle 10 minutes), MagicDNS copy mentions Tailscale, local refused copy no longer blames a remote agent, and the local store refreshes again once the LaunchAgent is registered.
- Discovered (unmanaged) listeners no longer render as ACTIVE while the ready count only includes file-backed profiles. Reopen Last Active and SSH port forwards ignore those hidden rows too.
- The "Hide hosts and addresses" toggle now updates the dashboard and Remote Hosts live (AppStorage), and ACTIVE hero cards mask hosts the same way list rows already did.
- Gateway agent updates can no longer hang forever on "Pushing agent…": each deploy step is killed at a 120s deadline with a pointed message, and Tailscale SSH re-auth prompts ("To authenticate, visit https://login.tailscale.com/…") are classified into remediation instead of stalling BatchMode ssh silently.
- DIRECT gateways accept an explicit **Deploy host** (e.g. an ssh-config alias like `spark`) used by Update to push the agent - the MagicDNS URL host hangs when the remote sshd is Tailscale SSH; a Tailscale install converting an SSH gateway now carries the proven host over.
- Unnamed port-claim folders (no MODEL*/REQUEST_MODEL/SERVER_MODEL_ID hint) are no longer stuck at "WARMING": their synthetic `port-N` identity is a placeholder, so readiness is proven by the endpoint serving any OpenAI `/v1/models` id, and the row adopts the served id as its visible name (previously "Port 8050" could never count toward the ready tally).
- A `SERVER_MODEL_ID=` flag in a claim's `flags.env` now reaches the profile (it was silently dropped by the claim scanner's flag whitelist), and a bare `MODEL_FILE=*.gguf` claim reports the `llama.cpp` runtime family instead of Unknown.
- Local `start-model-mac.sh` health-wait and `SERVER_ARGS_JSON` parse through the bundled Swift controller instead of `jq`, so LaunchAgent PATH (no Homebrew) can still start models.
- Activate on a remote agent no longer walks claims and live-probes every listener just to decide which managed profiles to stop; idle siblings skip `STOP_COMMAND`, and a failed sibling stop cannot abort `start()`.
- GB10 / DGX Spark VRAM chips no longer report host RAM used as VRAM. When nvidia-smi framebuffer is N/A, used is the compute-apps GPU-memory sum and total is the unified DRAM pool.
- Remote agent discovery no longer imports the agent module (cycle broken via `agent_core.py`); installer, embed, and SSH deploy push the third file.
- Gateway configs no longer project empty SSH/URL fields for the inactive kind. Deploy and SSH tunnels take `Connection.SSH` instead of minting a fake SSH gateway from a Direct URL.
- Remote gateway refresh no longer sticks on `DIRECT · ERROR` / "Request timed out" when the agent is healthy: the Mac client allows longer status/doctor HTTP deadlines, and the remote agent skips probing internal vLLM EngineCore/worker ports that were serializing `/api/status` for ~15s.
- Claim/command profiles that actually launch vLLM/llama.cpp now report the real runtime family (so Mac filters like "vLLM" show live remote servers instead of an empty board).
- Claim profiles no longer mark live HF/vLLM model directories as missing (`MODEL=` dirs were stuffed into `MODEL_FILE`); Intern-S2-Mobius-style servers now report ready without a false missing-weights warning.
- Allowed private-network HTTP for Direct/Tailscale gateways under App Transport Security and shortened transport errors.
- Made ready-count/refresh span all gateways; corrected remote-only empty/local/STALE states and added gateway online dots.
- Remote agent stop now reaps zombie/defunct model processes, treats them as not running, force-kills after a longer vLLM-friendly wait, and exposes `stop --force` / `kill-all`.
- Tailscale agent binds require a bearer token by default (`--allow-unauthenticated` opt-out); installer generates and prints the token.
- Watchdog no longer auto-starts a model after agent reboot from a leftover `active-profile` file (session-supervised crash recovery only).
- Keychain token saves now update existing items; previously edits to a saved controller token were silently discarded (`SecItemAdd` duplicate). Token edits are debounced, not saved per keystroke.
- Remote gateway thermos follow-ups: token-only gateway edits sync the live store; direct/Tailscale rows no longer advertise dead loopback rewrites; SSH destinations are option-terminated and reject leading `-`; ControlMaster sockets are per-tunnel-instance; embedded RemoteAgent files are verified at pack time.

## [1.3.0] - 2026-07-29

### Added
- Recognized `llama-swap` as an external OpenAI-compatible proxy runtime, with an example profile and docs for request-driven model swapping alongside menu-bar Activate.
- Optional controller bearer-token field in Settings (and widget AppStorage) so token-protected / `--unsafe-bind` controllers work from the menu bar.

### Changed
- Replaced the Python production controller with a native Swift service sharing contracts with `ModelSwitchboardCore`.
- Embedded the controller and LaunchAgent in app distributions and register it through `SMAppService`.
- Ported controller unit, conformance, fuzz-boundary, and real-service coverage to Swift Testing.
- Controller HTTP server is menu-bar / API-only: removed the browser dashboard HTML, `/` and `/index.html` routes, and `start-model-dashboard.sh`. `serve-web` still exposes `/api/*` for the app.
- Extended doctor report contracts to include `findings`, `next_steps`, and schema/version metadata.
- `stop-all-models.sh` now stops only PID-file-tracked processes by default; set `FORCE_ORPHANS=1` for the previous broad pgrep sweep.

### Removed
- Removed the Python controller, Python benchmark harness, Python Droid sync adapter, and the `/usr/bin/python3` runtime dependency.
- Browser-local dashboard UI (`Controller/web/dashboard.html`) and the `start-model-dashboard.sh` launcher that opened it.

### Fixed
- Aligned the menu-bar RAM readout with Activity Monitor by counting used memory as active + wired + compressed pages, so inactive file cache is no longer reported as used and the percentage no longer drifts from other stats apps.
- Kept the footer status badge inline (no wrapping) with a line limit and fixed-size layout, so it stays on one line in both fresh and stale controller states.
- Activated Finder as the frontmost app (`activateFileViewerSelecting`) when revealing the Profiles Folder from Settings, so the folder no longer opens behind the menu bar panel.
- Pinned controller-root resolution to the canonical `~/Library/Application Support/ModelSwitchboard/Controller` path so "Open Profiles Folder" reveals that folder, not a stale or relocated root.
- Stored the detached controller `Process` strongly for its lifetime so the embedded controller service is not prematurely deallocated and torn down while the app is running.
- Serialized start/stop/switch/benchmark mutations with a process-wide lock so concurrent HTTP workers cannot interleave lifecycle actions.
- Cleared the active-profile marker and suppressed the crash-recovery watchdog at the start of Stop so intentional stops are not undone mid-flight.
- Parsed HTTP request paths without query/fragment so `/api/*?…` routes match correctly against exact path equality.
- Refused to kill port listeners based on health-check success alone; require a strong command match, and ignore short PID markers that over-match.
- Default-denied non-loopback health/model-list probes unless `ALLOW_REMOTE_HEALTHCHECK=1` is set.
- Constrained `doctor undo` run ids to a safe character set under `.doctor/runs`.
- Hardened status-cache file permissions (`0700`/`0600`).
- Built Swift controller API URLs without percent-encoding `/` in multi-segment paths, and rolled back optimistic profile UI state when an action fails.

## [1.2.0] - 2026-07-03

### Added
- Added the redesigned Switchboard panel with ready-count header, system sparklines, runtime filters, active-model hero card, and compact model rows.
- Added full-width Benchmarks and Settings side panels with design-token styling.
- Added prefill-scaling benchmark data in controller payloads and the Benchmarks panel.

### Changed
- Refreshed README screenshots and release imagery for the new panel design.
- Let the menu bar item show ready counts and added theme, accent, and side-panel preferences.

### Fixed
- Prevented stale or cached running state from rendering as live active model state.
- Avoided caching stopped state before stop verification succeeds.
- Kept failed benchmark starts from arming the benchmark cooldown.

## [1.1.7] - 2026-06-09

### Added
- Installed `model-switchboardctl` and bash/zsh/fish completions from the source installer.
- Added installer regression coverage for quiet installs, verification, and completion generation.
- Added agent-facing controller and wrapper discovery surfaces for capabilities, triage, robot docs, doctor diagnostics, and mutating-command dry-run plans.

### Changed
- Hardened the app and controller installers with help flags, quiet/no-gum modes, preflight checks, atomic locks, install verification, and final uninstall guidance.
- `model-switchboardctl --json` output for mutating commands uses structured result envelopes, not raw controller pass-through.

### Fixed
- Added a launchd `PATH` to the controller LaunchAgent so runtime tools installed in `~/.local/bin`, Homebrew, and system locations can be found without per-profile overrides.
- Improved controller doctor findings for missing runtime executables with explicit `SERVER_BIN` remediation.
- Replaced generic profile action timeout errors in the app with action/profile-specific messages that include doctor diagnostics when available.

## [1.1.6] - 2026-05-17

### Added
- Added a terminal demo recording and refreshed screenshot assets for the README.

### Changed
- Redesigned the README hero and gallery around the current Base, Plus, benchmark, and controller workflows.
- Hardened controller profile parsing so `.env` profiles are declarative key/value data (not shell scripts), with explicit validation shared by the CLI and launcher.

### Fixed
- Preserved llama.cpp chat template arguments and launcher start timeouts when generating managed runtime commands.
- Removed a local filesystem path from the terminal demo source.

## [1.1.5] - 2026-05-02

### Fixed
- Verified Stop and Stop All results from the app after controller responses so lingering model processes surface as errors, not optimistic UI success.

## [1.1.4] - 2026-05-02

### Fixed
- Kept the dashboard open after model action clicks so users can see profiles transition through starting, stopping, and running states.
- Hardened controller shutdown so Stop and Stop All terminate child processes, process groups, and stale profile port listeners; model-serving Python processes no longer stay resident.

## [1.1.3] - 2026-05-02

### Added
- Added active-profile recovery in the controller so an activated local model profile is restarted when its process and health check both disappear.

### Fixed
- Fixed overnight local-model runs silently staying down after an MLX or other managed runtime crash.

## [1.1.2] - 2026-04-26

### Added
- Added a release privacy audit that scans tracked source and built app bundles for local user paths, private-key material, and common token-shaped secret values.
- Added README coverage for supported runtimes, providers, external endpoints, and model-level runtime tags.

### Changed
- Release verification now runs the privacy audit against app bundles before publication, and the installer now installs from the same stripped build output used for distribution.

### Fixed
- Stripped Mach-O debug/source metadata before signing so public DMGs and locally installed apps do not retain local build paths.
- Removed a personal path from a controller test fixture.

## [1.1.1] - 2026-04-26

### Added
- Added first-class runtime labels and tags for current OpenAI-compatible local launchers including Mistral.rs, MLC-LLM, LightLLM, FastChat, OpenLLM, Nexa, MLX Omni Server, MLX Serve, LiteLLM, TensorRT-LLM, and ONNX Runtime GenAI.

### Fixed
- Added explicit dashboard edge resize handles so resizing works from the left and right sides of the menu window.
- Preferred local model directories and files before remote model IDs when a profile provides both, avoiding accidental network fetches for adapter-based launchers.
- Preserved runtime labels, tags, and launch mode through Swift status mutations so profile cards keep displaying the controller's real runtime metadata.

## [1.1.0] - 2026-04-25

### Added
- Added universal launcher support for local model profiles, including llama.cpp, MLX, vLLM, Ollama, OpenAI-compatible servers, custom commands, and runtime-specific metadata tags.
- Added a live RAM utilization badge between CPU and GPU telemetry in the Plus menu header.
- Added safe button-action stress coverage that can simulate 10,000 menu and inspector clicks without starting local models.

### Changed
- Moved controller-side install guidance and live-controller expectations toward the `~/AI/modelswitchboard` root with profile storage under `model-profiles`.
- Expanded release and setup documentation around runtime selection, launcher tags, downloaded-DMG setup, and managed controller paths.

### Fixed
- Hardened model lifecycle shutdown, launcher log alias sanitization, and Droid sync compatibility on Python 3.9.
- Stabilized installed-app verification against the migrated controller root and live Plus app expectations.

## [1.0.7] - 2026-04-24

### Added
- Added regression coverage for loopback endpoint fast-fail cadence, managed-action suppression, and remote-profile probe skipping.

### Changed
- Reworked the localhost fast-fail path to reuse a dedicated probe session, use a lightweight `HEAD` probe against the model base URL, and back off from a 2-second startup window to a steadier cadence over time.

### Fixed
- Dropped dead loopback model endpoints out of the UI faster without waiting for the next controller refresh tick.
- Avoided redundant localhost probe churn immediately after app-driven start, stop, restart, activate, and stop-all actions.

## [1.0.6] - 2026-04-23

### Added
- Added app regression coverage for fresh, stale, and cached controller snapshots so the menu bar does not show live state when localhost models stop out of band.

### Changed
- Kept controller auto-refresh running for the lifetime of the app, including when the menu is closed.
- Tightened active-runtime refresh cadence from 30 seconds to 10 seconds and documented the always-resident lightweight polling model in `SETUP.md`.

### Fixed
- Stopped stale or cached localhost status from showing live running and ready counts in the menu bar.
- Marked stale running profiles as `STALE`, not `RUNNING`, until the next successful refresh, and updated the status-item tooltip to match.

## [1.0.5] - 2026-04-20

### Added
- Added `Scripts/bump-version.py` plus release-automation tests so version bumps update the repo consistently without hand-editing release files.

### Changed
- Updated `.github/workflows/release.yml` so a version bump pushed to `main` now builds, notarizes, and publishes the GitHub release automatically, while preserving manual and tag-driven releases.
- Documented the automated maintainer release flow in `README.md` and `SETUP.md`.

### Fixed
- Fixed local llama.cpp profile resolution so `MODEL_FILE` works with `MODEL_ROOT_HINT`, `~/AI/models`, and `../models` fallbacks without requiring `MODEL_ROOT`.
- Passed through llama.cpp `CHAT_TEMPLATE_KWARGS` and `CACHE_RAM`, which restores Qwen no-think setups without forcing `RUNTIME=custom`.
- Added `--root` support to the controller installer so LaunchAgent installs can target any controller checkout without plist hand-edits.

## [1.0.4] - 2026-04-20

### Added
- Added controller doctor validation for duplicate profile endpoints so conflicting `HOST:PORT` or `BASE_URL` assignments are called out before activation.
- Added controller regression coverage for loopback endpoint normalization, conflict reporting, and activation refusal.

### Changed
- Documented the unique-endpoint requirement in the setup docs so profile authors do not accidentally point two models at the same listener.

### Fixed
- Blocked `Activate`, `Start`, and `Restart` when a profile shares an endpoint with another profile.
- Prevented conflicted profiles from borrowing the same port listener PID and appearing to co-activate in the UI.

## [1.0.3] - 2026-04-19

### Added
- Added a footer benchmark viewer shortcut in Plus so the latest benchmark panel can be reopened without rerunning a job.
- Added regression coverage for inspector close/reopen timing, benchmark timestamp parsing, profile display ordering, and controller benchmark result validation.

### Changed
- Sorted profile cards deterministically by live state first, then local endpoint order for inactive profiles, so the app no longer reshuffles idle models across refreshes.
- Reformatted benchmark timestamps into readable local date/time output, not raw ISO strings in the panel.

### Fixed
- Fixed the side-panel lifecycle so closing Benchmark, Settings, or Help no longer requires defocusing the app before reopening another panel.
- Reduced inspector close jitter by deferring host-window refocus until the panel hide transition has actually completed.
- Prevented empty benchmark streams from being scored as fake ultra-high throughput and attached the underlying non-stream error to failed benchmark results for diagnosis.

## [1.0.2] - 2026-04-17

### Added
- Added `Scripts/release-preflight.sh` to validate release prerequisites, version alignment, script wiring, tests, and build readiness.
- Added a documented manual release checklist item for login-item exclusivity when both editions are installed.

### Changed
- Updated `.github/workflows/release.yml` to use `actions/checkout@v5`.
- Replaced release upload via `softprops/action-gh-release` with `gh release` to avoid Node runtime churn and support idempotent re-runs.
- Hardened `Scripts/verify-installed-app.sh` with AppleScript retry behavior and optional headless fallback mode via `MSW_VERIFY_UI=0`.

### Fixed
- Reduced flaky menu opening and foreground-app automation failures in installed-app verification.

## [1.0.1] - 2026-04-17

### Fixed
- Fixed login-item conflict behavior between Base and Plus so enabling one unregisters the companion edition.
- Added login-item companion bundle mapping tests.
- Hardened release compatibility for CI and notarized distribution verification.

### Security
- Added ignore patterns for local key artifacts (`*.p8`, `*.p12`, `*.pem`, `*.key`, `*.cer`, `*.crt`) and environment files.

## [1.0.0] - 2026-04-17

### Added
- Initial public release with Base and Plus editions.
- Signed/notarized DMG release pipeline.
- Controller contract, runtime adapters, benchmark flows, and docs.
