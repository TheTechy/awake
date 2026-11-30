# CLAUDE.md — Awake

Awake is a macOS menu bar caffeinate toggle. It keeps the Mac (and optionally the display) awake for a set time, until a set time, while a specific app runs, or until the user turns it off.

- What to build: `SPEC.md`
- Order to build it in: `PLAN.md` (milestones, templates, manual checks)

Open source on GitHub; people build it from source. Not sandboxed, not for the App Store, and no Apple Developer account required.

## Stack

- Swift 6 language mode with strict concurrency. SwiftUI first; AppKit only where SwiftUI can't do it.
- macOS 26.0 minimum deployment target.
- XcodeGen (`project.yml`) generates `Awake.xcodeproj`. **Never hand-edit or commit the `.xcodeproj`.**
- Build and test through the `make` targets, which wrap `xcodebuild`.
- One third-party dependency: `sindresorhus/KeyboardShortcuts` (SPM) for the global hotkey. **Ask before adding any other dependency.**
- IOKit for power assertions (`import IOKit.pwr_mgt`) and battery info (`import IOKit.ps`).

## Commands (from the repo root)

```
make gen     # regenerate Awake.xcodeproj from project.yml
make build   # debug build
make run     # build, quit any running copy, launch
make test    # unit tests
make lsp     # configure xcode-build-server so SourceKit-LSP works in VS Code
make clean
```

## How to work

1. Work on **one milestone from PLAN.md at a time**. Don't start the next milestone unless asked.
2. Before coding, briefly state your approach for the milestone.
3. After coding, run `make build` and `make test`, and fix every error and warning you introduced.
4. Tick completed checkboxes in PLAN.md. If you deviated from SPEC.md or PLAN.md, write a short note under the milestone saying what changed and why.
5. Finish with a summary: what you did, files touched, and the "Check by hand" steps the user should run.
6. If a requirement is ambiguous, ask rather than guess.

## Code rules

- `@Observable` models; `@MainActor` for UI state. No `ObservableObject` or Combine unless an API requires it.
- async/await; nothing blocking on the main actor.
- No force unwraps or `try!` outside tests.
- Log with `os.Logger` (subsystem = bundle ID, category = type name) via the small `AppLog` helper. No `print` in shipped code.
- Put system side effects behind small protocols so the logic can be unit-tested with fakes: `PowerAssertionProviding`, `BatteryMonitoring`, `AppTerminationWatching`, `Notifier`, and a clock.
- Keep files small (aim for under 300 lines). One main type per file.
- Icons: the menu bar uses the `BeanOff` and `BeanOn` template images in `Assets.xcassets` (see SPEC.md › Branding). Everywhere else, use SF Symbols. Don't add other image assets.
- User-facing strings are short and in British English.
- Tests: Swift Testing (`import Testing`) for new tests. Unit-test logic; no UI tests (the "Check by hand" lists cover the UI).
- **Never commit personal settings**: Team IDs, signing identities, absolute home paths, emails.

## Awake-specific notes

- Wrap IOKit assertions in a `PowerAssertion` class that releases in `deinit`, behind `PowerAssertionProviding`, so `AwakeController` can be tested with a fake.
- macOS releases assertions automatically if the app quits or crashes. Rely on that; don't build cleanup daemons.
- Check that it really works with `pmset -g assertions` in Terminal: an assertion named `Awake: …` should appear while active and disappear when stopped.
- Inject the time source (a `now: () -> Date` closure or a small `Clock` protocol) so timer logic is testable without waiting.

## macOS gotchas

1. **Menu bar only.** `LSUIElement = YES` in Info.plist, so there's no Dock icon.
2. **Settings window opens behind other apps.** Open it with `@Environment(\.openSettings)`, then call `NSApp.activate()`.
3. **Signing.** The project uses ad-hoc signing ("Sign to Run Locally"), so anyone can build with no Apple account. Locally built apps aren't quarantined, so Gatekeeper doesn't block them. Awake needs no privacy permissions (Accessibility and so on), so ad-hoc signing causes no problems here.
4. **Launch at login** (`SMAppService.mainApp`) works best when the app runs from `/Applications`. If the status is `.requiresApproval`, tell the user to approve it in System Settings → General → Login Items.
5. **Lid closed on battery.** No public API stops the Mac sleeping when the lid is closed on battery without an external display. Don't try to work around this; the popover says so.
