# Build Reference

The `ios-build` skill carries the loop — compile, test, screenshot, shutdown — on top of
`scripts/ios`. This file is the reference behind it: what the MCP server adds, why the device rule
exists, and how to recover when a command misbehaves.

## The Xcode MCP

`.mcp.json` registers the `xcode` server (`xcrun mcpbridge`). It acts on the open Xcode window and
its build cache, which is why a warm `BuildProject` costs about as much as a `git status`.

| Tool | Use it for |
| --- | --- |
| `BuildProject` | compile check — `errors: []` is green, cheaper than reading a log |
| `RunProject` / `StopProject` | Cmd+R and its inverse, with the launched process id |
| `GetConsoleOutput` | stdout, stderr and OSLog of that launch, regex-filtered |
| `XcodeListRunDestinations` / `XcodeSwitchRunDestination` | read and set the active destination |
| `RunAllTests` | per-test names and failures; it also inlines ~100 result rows, so the loop stays on `scripts/ios` |

MCP builds against Xcode's **active destination**, whatever the picker says — a destination picked
for a one-off investigation silently becomes the build target. Check it once per session and switch
it back to iPhone 18 Pro if it drifted.

## Why one device

- `xcodebuild test` clones the destination once per parallel test worker; those `Clone N of …`
  entries are half of how a machine accumulates simulators, the other half being each session that
  boots a device of its own. Tests here run on the device itself, so neither happens.
- A clone left behind by a killed run is inert but holds disk: `xcrun simctl delete <udid>` after
  finding it in `xcrun simctl list devices`.
- iPhone 18 Pro (iOS 27.0) is the pinned device. When the choice changes for good, change it in
  `scripts/ios` and in the skill, not per run.

## Gotchas

- The generic destination — `-destination 'generic/platform=iOS Simulator'` — fails on this
  toolchain: `swift-plugin-server produced malformed response`, and every `@Observable` / `@Model`
  site then reports an error. Nothing about it is cheaper; the device destination builds in seconds.
- The same malformed-response spray after a killed build means the incremental state is poisoned,
  not the source: `scripts/ios clean`, rebuild (~15 s), errors gone.
- `NextStepTests` is app-hosted (`TEST_HOST`), so a simulator destination is always required — there
  is no host-less `swift test` path for this target.
- DerivedData lives at `build/DD` (gitignored) and every run in this checkout shares it. A second
  branch or worktree gets its own copy rather than building over this one.
