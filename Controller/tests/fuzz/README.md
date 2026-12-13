# Controller parser fixtures

[`corpus/`](corpus/) holds regression inputs for declarative `.env` and JSON profiles. The test replays these files; it does not generate new inputs. It checks that malformed profiles are rejected and that shell-like text is treated as data.

```sh
swift test --filter nativeProfileParserReplaysFuzzCorpusWithoutExecutingLiterals
```

HTTP request parsing is tested separately in `Tests/ModelSwitchboardControllerTests/ControllerRouterTests.swift`.
