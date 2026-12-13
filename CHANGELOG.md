# Changelog

Changes since [2.1.0](https://github.com/AdityaVG13/Model-Switchboard/releases/tag/v2.1.0). See the [release history](https://github.com/AdityaVG13/Model-Switchboard/releases) for earlier versions.

## [2.2.0]

### Added

- Dashboard filters use the runtimes in your profiles. Rename chips or group runtimes under one name in Settings, or set `RUNTIME_LABEL` in a profile.
- Remote runtimes can report live decode and prefill rates through the optional `live` object in `/health`.

### Fixed

- Discovered remote launch folders honor `REQUEST_MODEL` for readiness and benchmarks. A responding server that reports the wrong model no longer makes a named profile look ready.
- The remote agent no longer loads TLS certificates for plain HTTP model probes.
- Status and port listings reuse a single launch-folder scan when profile loading and discovery use the same roots.
- Benchmarks report full-response latency, not time to first token. Starting a benchmark is blocked while another request is pending on the same host.
- SSH agent updates report a failed connection without quitting the app or clearing the last model list. Updates retain the remote agent's existing bind, port, and token settings.
- Local builds use an Apple Development signing identity when available. The installer restarts a stale controller job so it loads the updated binary.
- Doctor names the affected profile in each finding and recognizes an active app-managed controller job.
- Host storage switches to TB at one terabyte, and CPU usage no longer waits for the first full poll after opening the menu.
