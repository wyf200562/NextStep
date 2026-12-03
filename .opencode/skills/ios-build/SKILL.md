---
name: ios-build
description: Build, test and run NextStep on the simulator — compile（编译/构建）、run the test suite（跑测试）、launch the app（启动/预览界面）、take a simulator screenshot. Use before typing any xcodebuild command, or when a build, test or simulator launch is needed.
---

# Build, Test, Run on the Simulator

Every compile, test and launch goes through `scripts/ios`. It owns the scheme, `build/DD` and the
one simulator, so no run needs an `xcodebuild` line typed by hand.

## 1. Compile

`scripts/ios build` — quiet `xcodebuild` against iPhone 18 Pro, boots nothing. Done when it prints
`ok    -quiet build` and exits 0. On failure it already prints the first 20 `error:` lines; the
whole log is `build/logs/build.log`.

## 2. Test

`scripts/ios test` — the whole suite (~650 tests) on the device, `-parallel-testing-enabled NO`, so
no clone devices appear. Done when it exits 0. Narrow it with
`scripts/ios test -only-testing:NextStepTests/AppContainerTests`; the full log is
`build/logs/test.log`.

## 3. Look at the screen

`scripts/ios run` installs and launches on iPhone 18 Pro; `scripts/ios screenshot build/shot.png`
captures the current screen. Done when the screenshot shows the screen you changed — not when the
app merely launched.

`scripts/ios shutdown` ends the session with no booted device; `scripts/ios clean` drops
`build/DD`.

## Two rules that keep the loop cheap

- Build against the device, by name. `-destination 'generic/platform=iOS Simulator'` breaks macro
  expansion on this toolchain (`swift-plugin-server produced malformed response`), and every
  `@Observable` / `@Model` site then reports an error that isn't in the source.
- Target the one device: no `simctl create`, no new picker entry. A one-off need is
  `IOS_SIM_NAME="iPhone Air" scripts/ios build`.

## When Xcode has the workspace open

The `xcode` MCP (`xcrun mcpbridge`) drives the open Xcode window and reuses its build cache:
`BuildProject` answers in under a second with `errors: []`, `RunProject` is Cmd+R and returns the
process id. Keep the loop on `scripts/ios` — `RunAllTests` inlines ~100 result rows — and reach for
MCP for structured build errors and app logs (`GetConsoleOutput`, `StopProject`).

The tool table, the clone mechanism behind the device rule, and the recovery steps for a poisoned
incremental build are in `docs/agents/build.md`; read it when a command here misbehaves.
