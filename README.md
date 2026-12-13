<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Resources/Brand/title-dark.svg">
  <img src="Resources/Brand/title-light.svg" alt="Model Switchboard" width="560">
</picture>

<p>
  <em><strong>Flip between local LLM runtimes from your menu bar.</strong></em><br/>
  <strong>Activate one runtime, or stop everything.</strong>
</p>

<p>
  <a href="https://github.com/AdityaVG13/Model-Switchboard/releases/latest"><img alt="Download DMG" src="https://img.shields.io/badge/Download-DMG-007AFF?style=for-the-badge&logo=apple&logoColor=white"></a>
  <a href="https://github.com/AdityaVG13/Model-Switchboard/stargazers"><img alt="Star on GitHub" src="https://img.shields.io/github/stars/AdityaVG13/Model-Switchboard?style=for-the-badge&logo=github&label=Stars&color=181717&cacheSeconds=300"></a>
  <a href="SETUP.md"><img alt="Docs" src="https://img.shields.io/badge/Docs-SETUP.md-1F6FEB?style=for-the-badge&logo=readthedocs&logoColor=white"></a>
</p>

<p>
  <a href="VERSION"><img alt="Version" src="https://img.shields.io/badge/version-2.2.0-blue?style=flat-square"></a>
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-green?style=flat-square"></a>
  <a href="#requirements"><img alt="Platform" src="https://img.shields.io/badge/macOS-14%2B-lightgrey?style=flat-square&logo=apple&logoColor=white"></a>
  <a href="Package.swift"><img alt="Swift" src="https://img.shields.io/badge/swift-6.0-orange?style=flat-square&logo=swift&logoColor=white"></a>
  <a href="https://github.com/AdityaVG13/Model-Switchboard/actions/workflows/release.yml"><img alt="Release" src="https://img.shields.io/github/actions/workflow/status/AdityaVG13/Model-Switchboard/release.yml?branch=main&style=flat-square&logo=githubactions&logoColor=white&label=release"></a>
  <a href="CHANGELOG.md"><img alt="Next release notes" src="https://img.shields.io/badge/changelog-next%20release-EF6155?style=flat-square"></a>
</p>

<br/>

<table>
<tr>
<td align="center" width="58%" valign="middle">
  <img src="Resources/Brand/terminal-demo.gif" alt="Terminal demo: model-switchboardctl summary, inventory, and profile directory" width="560"/>
</td>
<td align="center" width="42%" valign="middle">
  <img src="Resources/Brand/panel-plus-dark.png" alt="Model Switchboard menu bar panel: ready count, CPU/RAM/GPU sparklines, runtime filter, active-model hero card with live tok/s, and a dense standby model list" width="360"/>
</td>
</tr>
</table>

</div>

---

Running local models on an Apple Silicon Mac often means juggling terminal windows and ad-hoc launch scripts, with no single view of **what's actually running.** Model Switchboard puts whatever runtimes you use -- any server with an OpenAI-compatible endpoint, on this Mac or a remote box -- behind **one menu bar panel.**

Click **Activate**. Every other model stops. The one you picked comes up at an OpenAI-compatible endpoint. Readiness comes from health probes, not process presence alone.

---

<table>
<tr>
<td align="center" width="33%" valign="top">
<h3>Activate</h3>
<p>Pick a profile. Click <strong>Activate</strong>. Every other model stops. The chosen runtime comes up at an OpenAI-compatible endpoint, and the menu bar reflects the state in real time.</p>
</td>
<td align="center" width="33%" valign="top">
<h3>Probe-based readiness</h3>
<p>A profile is marked ready when a real <code>/v1/models</code> probe (or your custom HTTP check) succeeds. If a managed runtime crashes overnight, the controller restarts it automatically.</p>
</td>
<td align="center" width="33%" valign="top">
<h3>Any runtime, one contract</h3>
<p>No list of approved runners. A profile names its runtime and how to start it; the dashboard filters build themselves from the runtimes you actually use. See <a href="#runtimes">Runtimes</a>.</p>
</td>
</tr>
</table>

---

## What's in the panel

**`Activate` stops every other profile and brings the chosen one up.** The previous process is stopped on switch, not left loaded. Profiles are marked **ready** after a successful `/v1/models` probe (or your custom HTTP check). The UI is **SwiftUI** with `MenuBarExtra`. The app does not ship Electron, a bundled inference engine, or a resident background worker that keeps the CPU busy when idle.

<table>
<tr>
<td align="center" width="50%" valign="top">
  <img src="Resources/Brand/panel-plus-dark.png" alt="Model Switchboard menu bar panel: ready count, CPU/RAM/GPU sparklines, runtime filter, active-model hero card with live tok/s, and the standby model list" width="320"/>
  <p><strong>Panel</strong><br/>One-tap <code>Activate</code> / <code>Stop</code> per model, hero card for the live model, live CPU / RAM / GPU sparklines, benchmark tok/s inline, <code>Sync Droid</code>, and the Benchmarks side panel.</p>
</td>
<td align="center" width="50%" valign="top">
  <img src="Resources/Brand/panel-benchmarks.png" alt="In-app Benchmarks panel: latest-run summary, response time by context, and ranked best-decode bars per model" width="320"/>
  <p><strong>Benchmarks panel</strong><br/>See decode rates and full-response latency for local and remote models, and export the selected report as CSV. Each host keeps its latest JSON and Markdown reports. See <a href="SETUP.md#benchmark-artifacts">benchmark artifacts</a> for paths and timing details.</p>
</td>
</tr>
</table>

---

## Runtimes

Model Switchboard can check and benchmark an OpenAI-compatible endpoint. To start and switch servers, give Model Switchboard a launch command, a binary, or a profile for a built-in adapter:

| You have | Profile says |
|---|---|
| A server binary or script | `RUNTIME=<any name>` plus `START_COMMAND=...` (or `SERVER_BIN=...`) |
| Something already running (desktop app, proxy, another box) | `LAUNCH_MODE=external` plus `BASE_URL=...` |
| A launch folder on a remote gateway | Nothing -- the agent discovers it and names the runtime from what the launcher `exec`s |

**The dashboard filters build themselves.** The strip shows *All*, *Running*, and each runtime your profiles actually use across this Mac and every gateway, most-used first. Runners you don't use never appear. *Settings → Dashboard filters → Custom* pins a fixed set instead.

**Chips are named after the runner.** A `START_COMMAND` profile is labelled by the program it launches (`tensorfold serve ...` shows as **tensorfold**); one hidden behind a shell script or container shows as **Custom**. Rename any chip with the pencil in *Settings → Dashboard filters*; giving it another chip's name merges the two (handy when one runner is packaged differently on two hosts), and clearing the name splits them again. Set `RUNTIME_LABEL=` in a profile to name it everywhere, remote gateways included.

A few common runtimes also have built-in launch adapters that turn `MODEL_PATH`, `CONTEXT_SIZE`, and friends into the right flags, so their profiles can skip `START_COMMAND`; that table lives in [Controller/RUNTIME_SUPPORT.md](Controller/RUNTIME_SUPPORT.md). Use `RUNTIME_TAGS` for model-level traits such as `coding`, `q8`, `long-context`, `vision`, or `agentic`.

---

## Remote gateways

Remote Linux/Unix hosts appear as named panel sections; ready-count and `Stop
Everything` span all gateways.

| Item | Summary |
|---|---|
| Install/pair/update | In *Settings → Remote Gateways*, paste a `modelswitchboard-gateway://` pairing code, or enter `user` + `host` and click **Install Agent on Host**. **Update** on the dashboard, Remote Hosts, or Settings pushes the bundled agent over SSH and refreshes models. `curl \| bash` is the no-app fallback. |
| SSH (recommended) | Loopback-only agent; app-managed `BatchMode` tunnel uses your SSH config/keys/agent, never passwords, and forwards model ports for Mac-reachable copied URLs. |
| Tailscale/direct | `--tailscale` binds only the WireGuard tailnet address and uses MagicDNS without a tunnel. Plain-LAN non-loopback binds require `--unsafe-bind` plus a ≥16-byte bearer token stored in Keychain. |
| Profiles/runtimes | Remote default: `~/model-profiles/`; Mac controller also supports `--profiles-dir`. `link` scans existing `.env` / `.json`. Port-claim launch folders are discovered automatically; use `START_COMMAND` for anything else. |

See [RemoteAgent/README.md](RemoteAgent/README.md) for commands, auth/security,
discovery/API routes, and troubleshooting; also see [SETUP.md](SETUP.md#remote-gateways).

---

## One app

There is a single **Model Switchboard.app** under `~/Applications/` with everything in it: profile switching, live utilization badges, benchmarks, reopen-last, and integrations.

Previously there were Base and Plus editions. Base installs update in place and gain every feature automatically. If you ran Plus, install the unified app once: profiles, benchmarks, and controller data carry over, and remote gateways import on first launch. You can then delete the old `Model Switchboard Plus.app` (source installs remove it automatically).

---

## Requirements

- **macOS 14** (Sonoma) or later
- **Apple Silicon recommended.** Intel Macs run the app fine, but *MLX runtimes require Apple Silicon*
- A running **controller** that exposes the [controller contract](SETUP.md#controller-api-contract). This repo ships a reference controller under `Controller/`

---

## Download

**Signed DMG (recommended).** Grab the latest from **[Releases](https://github.com/AdityaVG13/Model-Switchboard/releases/latest)**:

- `Model-Switchboard-<version>.dmg`

Open, drag to `Applications`, launch.

**From source.**

```bash
git clone https://github.com/AdityaVG13/Model-Switchboard.git
cd Model-Switchboard
./Scripts/install.sh
```

The installer places a fresh build under `~/Applications/` and installs `model-switchboardctl` to `~/.local/bin`. It writes bash/zsh/fish completions and registers the app with Launch Services. It also forces a Spotlight import so Raycast and Alfred pick it up. Use `./Scripts/install.sh --help` for quiet mode, custom install paths, `--verify`, and `--skip-open`.

Agent-facing CLI entrypoints: `model-switchboardctl capabilities`, `robot-docs guide`, `triage`, and `doctor --json` for machine-readable contracts, paste-ready guidance, one-call health triage, and structured diagnostics. Mutating commands (`start`, `stop`, `restart`, `switch`/`activate`, `stop-all`) accept `--dry-run`/`--plan`. Add `--json` for a structured result envelope.

---

## Quickstart

*Model Switchboard is the control surface. It does not run models itself.* A downloaded app already embeds the local controller. You still need model weights and a runtime (`llama-server`, MLX, Ollama, …) on the machine that will serve them.

**1. Open the menu bar icon.** First launch registers the embedded controller. If macOS asks, allow Model Switchboard in **System Settings → General → Login Items & Extensions**.

**2. Add a profile.** The board starts empty on purpose. Open **Settings → Open Profiles Folder**. That folder is:

```text
~/Library/Application Support/ModelSwitchboard/Controller/model-profiles
```

Copy a file from the `examples/` subfolder into that folder, rename it, and replace every placeholder (`MODEL_PATH`, `MODEL_DIR`, `SERVER_BIN`) with paths that exist on *this* Mac. A minimal `llama.cpp` example:

```env
DISPLAY_NAME=Qwen 3.5 35B Local
RUNTIME=llama.cpp
MODEL_PATH=/path/to/model.gguf
PORT=8080
REQUEST_MODEL=qwen35-local
SERVER_MODEL_ID=qwen35-local
```

**3. Refresh, then click `Activate`.** Every other model stops. The one you picked comes up at an OpenAI-compatible endpoint.

Every profile must resolve to a unique endpoint. Reusing the same `HOST:PORT` or `BASE_URL` across two profiles is a configuration error. The controller doctor will flag it.

**Optional: a remote GPU box.** Settings → Remote Gateways → paste a `modelswitchboard-gateway://` pairing code, or enter `user` + `host` and click **Install Agent on Host**. See [RemoteAgent/README.md](RemoteAgent/README.md).

> Using your own runtime or launcher? Name it in `RUNTIME=` and give the command in `START_COMMAND=`; it gets its own dashboard filter automatically. See [Runtimes](#runtimes).

<details>
<summary><strong>I already downloaded the app; create profiles for the runtimes I have</strong></summary>

<br/>

Paste this prompt into your favorite AI agent:

```text
I already downloaded Model Switchboard on my Mac. The local controller is already embedded; do not clone the repo or run Controller/install-model-switchboard-controller.sh unless I ask.
Create working model profiles for the runtimes I actually have installed, and make the configuration portable instead of hardcoding your own assumptions.
Rules:
- This is macOS-only, and that is intentional.
- Do not hardcode Homebrew paths, repo-local build paths, or personal directories unless you first verify they exist on this machine.
- Put profiles in ~/Library/Application Support/ModelSwitchboard/Controller/model-profiles (not ~/model-profiles unless I already saved that path in Settings). Copy from the examples/ subfolder; leave examples/ itself as templates.
- Prefer profile-driven config:
  - `MODEL_PATH` or `MODEL_FILE` with `MODEL_ROOT` for llama.cpp
  - `MODEL_DIR` or `MODEL_REPO` for MLX
  - `SERVER_BIN` when a runtime binary is not already on PATH
  - A named `RUNTIME` plus `START_COMMAND` or `SERVER_BIN` for launchers without a native adapter yet
  - JSON profiles for structured values; `.env` profiles are declarative key/value files, not shell scripts
- Use the controller contract and profile format documented in this repo's `SETUP.md`.
- Verify that each profile can be started, health-checked, and stopped cleanly.
- If something is missing, inspect the machine and ask me only the minimum necessary question.
End state:
- Model Switchboard opens with valid profiles visible
- `Activate` works
- health checks report ready when the endpoint responds successfully
- nothing is tied to one specific Mac beyond what is truly installed here
```

</details>

---

## Troubleshooting

If something looks off, these labels tell you what the app is seeing right now:

| Label | Where it appears | Meaning |
|---|---|---|
| `RUNNING` | Profile card badge | Process is currently running. |
| `NOT RUNNING` | Profile card badge | Process is not running. |
| `STARTING` / `STOPPING` / `RESTARTING` / `ACTIVATING` | Profile card badge | Action is in progress for that profile. |
| `STALE` | Footer chip near the clock | Last successful status refresh is older than ~45 seconds. |
| `CACHED` | Footer chip near the clock | Controller was temporarily unavailable and the app is showing last cached status. |
| `ERROR` | Footer chip near the clock | Latest refresh or action returned an error. |
| `RUNNING` / `READY` | Benchmarks panel | Benchmark job is active / no benchmark currently running. |

---

## What's new

See **[CHANGELOG.md](CHANGELOG.md)** for changes in the next release and **[Releases](https://github.com/AdityaVG13/Model-Switchboard/releases)** for earlier notes and signed DMG downloads. Current version: **2.2.0**.

---

## Integrations

- **Raycast**: extension scripts under [`Integrations/Raycast/`](Integrations/Raycast/) call the same controller API the menu bar uses.
- **SwiftBar**: drop-in plugin at [`Controller/swiftbar/local-models.15s.sh`](Controller/swiftbar/local-models.15s.sh). It renders the same status, start, stop, and restart actions in any SwiftBar-friendly menu.
- **Factory Droid**: `Sync Droid` pushes managed profiles into Droid's custom-model settings.

---

## Deep docs

Deeper material:

> **[SETUP.md](SETUP.md)**: first-launch path, profile formats, supported runtimes, health checks, controller API contract, build-from-source flow, release pipeline, Raycast power-user notes, troubleshooting, and known limitations.
> **[Controller/RUNTIME_SUPPORT.md](Controller/RUNTIME_SUPPORT.md)**: canonical runtime table, launch modes, profile templates, readiness modes.
> **[CHANGELOG.md](CHANGELOG.md)**: changes in the next release.

*The app's **Help** button is a short in-app version of the first-launch path. This repo's SETUP.md is the full reference.*

---

## Contributing

PRs, issues, and profile recipes are welcome. A few ground rules that keep the project reusable:

- **Keep the app generic.** Runtime-specific behavior belongs in the controller or a profile manifest.
- **The controller HTTP contract is the stability boundary.** Make additive changes only.
- External tools stay **optional integrations**, never required features.
- Ship a runnable example with any new adapter.

**`Sync Droid` is currently Factory-Droid-specific** because that's the agent I run. The integration slot is generic; the adapter is not. **PRs that add sync adapters for other local-model terminals or agentic tools are welcome** -- for example **Cursor**, **Windsurf**, **OpenAI Codex CLI**, **Zed**, **Continue**, **Aider**, **LM Studio**, **Ollama chat frontends**, or any **OpenAI-compatible consumer**.

If you build one, implement the adapter in `ModelSwitchboardControllerCore` and register it with the native integration service. It then appears in the menu automatically. Full contributor guidance lives in [SETUP.md](SETUP.md).

Before opening a PR:

```bash
swift test && ./Scripts/check-cycles && ./Scripts/build-app.sh
```

For maintainers, release prep is scriptable instead of hand-editing version files:

```bash
./Scripts/bump-version patch   # or minor / major / x.y.z
./Scripts/release-preflight.sh
```

---

## License

**[MIT](LICENSE)** © 2026 AdityaVG13

<div align="center">

<br/>

*Model Switchboard is a solo side project, open-sourced for free.*

If it saves you time flipping between local models, a small tip helps cover the API and tooling bills that keep it moving forward.

<a href="https://ko-fi.com/AdityaVG13">
  <img src="https://img.shields.io/badge/Ko--fi-Buy%20me%20a%20coffee-FF5E5B?logo=ko-fi&logoColor=white&style=for-the-badge" alt="Support on Ko-fi">
</a>

</div>
