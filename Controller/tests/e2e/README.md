# Controller HTTP integration test

This test starts `ControllerHTTPServer` in the test process on `127.0.0.1`. It uses a temporary controller root and checks that `/api/status` rejects a request with no token and returns the profile list with the configured bearer token. It stops the listener at the end. It does not exercise LaunchAgent registration or the installed app.

```sh
swift test --filter nativeHTTPServerPassesRealServiceE2E
```
