# Awake — build plan

Work one milestone at a time. Tick the boxes as you go, and add a note under a milestone if you deviate from the spec.

## Prerequisites (the user does these once)

- Xcode 26 or later, selected with `sudo xcode-select -s /Applications/Xcode.app`
- `brew install xcodegen xcode-build-server`
- VS Code with the **Swift** extension (`swiftlang.swift-vscode`)

## Milestone 1: Project scaffolding and empty menu bar app

- [x] `.gitignore`, `project.yml` and `Makefile` from the templates below. Ask the user for their GitHub username for the bundle ID prefix (`io.github.<username>`).
- [x] `LICENSE` (ask the user which licence; suggest MIT)
- [x] `README.md`: one-paragraph description, requirements, and build-from-source steps (`git clone`, `brew install xcodegen`, `make run`, optional copy to `/Applications`). Note that no Apple Developer account is needed.
- [x] `AppLog` and `LaunchAtLogin` helpers in `Sources/Services/`
- [x] Keep the existing `Sources/Resources/Assets.xcassets` (BeanOff and BeanOn are already there; see SPEC.md › Branding)
- [x] `AwakeApp.swift` with a `MenuBarExtra` (`.window` style), the `BeanOff` icon, a placeholder popover with Quit, and a `Settings` scene with a Launch at login toggle
- [x] One passing unit test
- [x] `make build`, `make test` and `make lsp` all work

**Notes (Milestone 1):**
- Bundle ID prefix is the placeholder `io.github.changeme` (the template's `CHANGE_ME` has an underscore, which isn't valid in a bundle ID). Change it to `io.github.<your-github-username>`. LICENSE is MIT, with copyright "Awake contributors".
- `Sources/Resources/Assets.xcassets` and `Design/` were extracted from `awake-kickoff.zip` (they weren't in the repo yet).
- `LaunchAtLogin` depends on a small `@MainActor` `LoginItemService` protocol (which `SMAppService` conforms to) so it can be unit-tested with a fake.
- `project.yml`: `AwakeTests` sets `GENERATE_INFOPLIST_FILE: YES`. Without it the test bundle can't be signed and `make test` fails.
- `Makefile`: `build` and `test` pass `-destination 'platform=macOS,arch=$(uname -m)'` to stop the "multiple matching destinations" warning. `lsp` now depends on `build` and points `buildServer.json`'s `build_root` at `./build`, where `make` builds, instead of Xcode's default DerivedData.

**Check by hand:** `make run` puts an outline coffee bean in the menu bar (tinted correctly in light and dark mode) and no Dock icon. The popover opens, and Quit works. Settings opens in front of other apps. VS Code shows code completion in Swift files.

### Template: `project.yml`

```yaml
name: Awake
options:
  bundleIdPrefix: io.github.CHANGE_ME
  deploymentTarget:
    macOS: "26.0"
  createIntermediateGroups: true
packages:
  KeyboardShortcuts:
    url: https://github.com/sindresorhus/KeyboardShortcuts
    from: "2.0.0"
settings:
  base:
    SWIFT_VERSION: "6.0"
    MACOSX_DEPLOYMENT_TARGET: "26.0"
    ENABLE_HARDENED_RUNTIME: YES
    CODE_SIGN_STYLE: Manual
    CODE_SIGN_IDENTITY: "-"          # ad-hoc: anyone can build, no Apple account
    DEVELOPMENT_TEAM: ""
    MARKETING_VERSION: "0.1.0"
    CURRENT_PROJECT_VERSION: "1"
targets:
  Awake:
    type: application
    platform: macOS
    sources: [Sources]
    info:
      path: Sources/Info.plist
      properties:
        LSUIElement: true               # menu bar only, no Dock icon
        CFBundleDisplayName: Awake
        LSApplicationCategoryType: public.app-category.utilities
    entitlements:
      path: Sources/Awake.entitlements
      properties:
        com.apple.security.app-sandbox: false
    dependencies:
      - package: KeyboardShortcuts
  AwakeTests:
    type: bundle.unit-test
    platform: macOS
    sources: [Tests]
    dependencies:
      - target: Awake
schemes:
  Awake:
    build:
      targets:
        Awake: all
        AwakeTests: [test]
    test:
      targets: [AwakeTests]
```

### Template: `Makefile` (recipe lines start with a real tab)

```make
APP        := Awake
PROJECT    := $(APP).xcodeproj
DERIVED    := build
APP_PATH   := $(DERIVED)/Build/Products/Debug/$(APP).app

.PHONY: gen build run test lsp install clean

gen:
	xcodegen generate --quiet

build: gen
	xcodebuild -project $(PROJECT) -scheme $(APP) -configuration Debug \
	  -derivedDataPath $(DERIVED) -quiet build

run: build
	-pkill -x $(APP)
	open $(APP_PATH)

test: gen
	xcodebuild -project $(PROJECT) -scheme $(APP) -derivedDataPath $(DERIVED) -quiet test

lsp: gen
	xcode-build-server config -project $(PROJECT) -scheme $(APP)

install: build
	-pkill -x $(APP)
	rm -rf /Applications/$(APP).app
	cp -R $(APP_PATH) /Applications/

clean:
	rm -rf $(DERIVED) $(PROJECT) buildServer.json
```

### Template: `.gitignore`

```
.DS_Store
build/
*.xcodeproj/
buildServer.json
.build/
.swiftpm/
xcuserdata/
```

## Milestone 2: Power assertions and the controller

- [x] `PowerAssertionProviding` protocol and IOKit implementation (create, release in `deinit`, named assertion)
- [x] `AwakeMode`, `AwakeRequest` and `AwakeController` with `start`, `stop` and `extend`, using an injected clock
- [x] Scheduler task: ends timed modes; handles wake-after-end
- [x] Unit tests with a fake assertion provider and a fake clock: start/stop, replace mode, extend, indefinite stays on, until-time rolls to tomorrow, end after sleep

**Notes (Milestone 2):**
- `PowerAssertionProviding.acquire(kind:name:)` returns a `PowerAssertionHolding` object, and the assertion is released when that object is freed. The real one is `PowerAssertion` (IOKit, released in `deinit`). The fake tracks its tokens with weak references, so the tests check that assertions really get released.
- The time source is a `clock: () -> Date` closure, plus an injected `sleep` closure for the scheduler. Tests drive time with `tick()` and a `FakeClock`.
- `AwakeController.now` is stored and updated on each tick, so `remaining` changes in step with the scheduler (rather than on every view read) and is never negative.
- Wake handling sits behind a small `WakeObserving` protocol (`SystemWakeObserver` watches `NSWorkspace.didWakeNotification`), so "end after sleep" can be tested.
- `keepDisplayOn` is changed with `setKeepDisplayOn(_:)`. It isn't saved yet (default on); Settings and the popover wire it up later.
- `extend` swaps the assertion so its name shows the new end time.
- The popover has temporary **Start 1 min** and **Stop** buttons, marked `TEMPORARY`, for Milestone 3 to remove.

**Check by hand:** add a temporary "Start 1 min" button. Run `pmset -g assertions` and see `Awake: …`, then see it disappear after about a minute.

## Milestone 3: Popover UI and menu bar label

- [x] Popover laid out as in the spec: big toggle, quick durations (including ∞ for Indefinitely), Until…, Keep display on, +15m when timed, lid help text
- [x] Label: `BeanOn` or `BeanOff`, plus optional remaining time (`47m`, `1h 12m`, `∞`)
- [x] Remove the temporary button from Milestone 2
- [x] Unit tests for label formatting

**Notes (Milestone 3):**
- The big toggle always starts **Indefinitely** for now. The "default mode" setting comes in Milestone 6.
- The **While app runs…** row is left for Milestone 4. The popover has no "custom minutes" option either, since the spec's popover layout doesn't include one. Add it later if wanted.
- **Keep display on** and **Show time remaining in menu bar** are saved in `UserDefaults` (keys in `PreferenceKey`, both default on). Milestone 6 only needs to add the Settings controls.
- Remaining time is rounded **up** to the minute, so the last minute shows `1m`, never `0m` or less. The detail line says `Ends tomorrow 09:00` when the end isn't today.
- The popover header has a small green dot when on.

**Check by hand:** each quick duration works. Until… with a time two minutes ahead ends on time. ∞ stays on until switched off. The countdown ticks down once a minute. +15m extends. Toggling Keep display on changes the assertion type in `pmset`.

## Milestone 4: While app is running

- [x] App picker listing `NSWorkspace.shared.runningApplications` where `activationPolicy == .regular`, with icon and name, sorted by name
- [x] `AppTerminationWatching` based on `didTerminateApplicationNotification`, matching on bundle ID
- [x] Refuse to start if the app isn't running, with an inline message
- [x] Tests with a fake watcher

**Notes (Milestone 4):**
- `AppTerminationWatching` also has `isRunning(bundleID:)` (for the refusal check) and `stopWatching()`. Watching follows the mode: it starts on `.whileRunning` and stops when the mode changes or stops.
- When the app quits, Awake checks `isRunning` again before stopping, so it stays on while another copy of the same bundle ID runs.
- The picker list is `RunningAppsList`, an `@Observable` list that refreshes when apps launch, quit or activate. It leaves out Awake itself and repeat bundle IDs.
- The chosen app's name is remembered, so if the app quits before you press Start, Start shows "X isn’t running." rather than silently doing nothing. A refusal keeps the current mode.

**Check by hand:** choose TextEdit, then quit TextEdit. Awake turns off within 2 s.

## Milestone 5: Battery safety and notifications

- [x] `BatteryMonitoring` (IOKit power sources), polled every 60 s while active
- [x] Cut-off rule (on battery and below threshold) with unit tests, including "never on AC"
- [x] `Notifier` using UserNotifications. Ask permission on first use. Send for ended, app quit and battery cut-off.

**Notes (Milestone 5):**
- **No separate battery timer:** the single scheduler task now runs whenever Awake is on, waking at least every 60 s, and each tick also checks the battery. This keeps the spec's "one scheduler task".
- **Threshold:** read from `UserDefaults` (`batteryThreshold`, default 20, 0 = Off) on every check, so the Milestone 6 setting takes effect immediately. Cut-off is strictly below the threshold.
- **Not in the spec:** starting while on battery below the threshold is **refused** with "Battery is below 20%." rather than starting and cutting off within a minute.
- **Not in the spec:** "Notify when Awake ends" (`notifyOnEnd`, default on) covers the timer and app-quit notifications. Battery cut-offs are always notified, because they're a safety stop.
- **Notification text:** title "Awake turned off", body "Time’s up." / "TextEdit quit." / "Battery at 19%." (`StopReason` now holds the app name and battery percent). Stopping it yourself never sends a notification.
- **Permission and banners:** `UserNotifier` asks for permission on the first notification. A delegate shows banners even while Awake is the active app.
- **Tests:** they share a `TestHarness` of fakes (battery, notifier, throwaway `UserDefaults`, and so on).

**Check by hand:** set the threshold above your current charge, unplug, and Awake turns off with a notification. Plug back in, start again, and it stays on.

## Milestone 6: Settings and hotkey

- [x] Settings: Launch at login, default mode, show remaining time, battery threshold, notify on end, hotkey recorder
- [x] `KeyboardShortcuts.Name.toggleAwake`, which toggles with the default mode
- [x] Settings take effect immediately

**Notes (Milestone 6):**
- `AwakeController.toggle()` and `startDefault()` read the default mode from `UserDefaults` when they run. Both the big switch and the hotkey use them. The controller doesn't import KeyboardShortcuts; `Hotkey.register(toggling:)` connects them once in `AwakeApp.init`.
- **Taking effect immediately:** all settings are read when used. Changing the battery threshold also runs a battery check straight away instead of waiting up to 60 s.
- **Hotkey refusals:** if the hotkey can't start (for example, battery below the cut-off), the reason appears in the popover, but nothing pops up. Turning it off with the hotkey never notifies.
- Settings window sections: Launch at login; hotkey and default mode; battery cut-off and notifications; menu bar.

**Check by hand:** set a hotkey and toggle from another app. Run `make install`, turn on Launch at login, log out and in, and Awake is in the menu bar and Off.

## Milestone 7: Polish

- [x] Accessibility labels on icon-only buttons
- [x] App icon: the user builds `AppIcon.icon` in Icon Composer from `Design/AppIcon-Foreground.svg`; then wire it up in `project.yml` (SPEC.md › Branding)
- [x] README: `Design/Bean-Logo.svg` at the top, a screenshot placeholder and a short feature list
- [x] Review all acceptance criteria in SPEC.md and tick them

**Notes (Milestone 7):**
- **Accessibility:**
  - The menu bar item reads "Awake", with a value such as "On, 47 minutes left". The popover status reads the same way, so VoiceOver never says "47 m".
  - The two Start buttons have their own labels ("Start until end time", "Start while app runs"), and the pickers are named "End time" and "App to wait for".
  - The ∞ and +15m buttons already had labels, and the status dot is hidden from VoiceOver.
- **App icon (not done the way the plan said):** I wrote `Sources/Resources/AppIcon.icon` by hand rather than you building it in Icon Composer. It has the espresso `#1C1917` fill and `AppIcon-Foreground.svg` as the single layer, with neutral shadow and translucency. `actool` compiles it with no warnings. It's wired up with `ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon`. Open it in Icon Composer to adjust the glass, dark and tinted variants.
- **README:** the logo is `Design/Bean-Logo.svg`, a dark bean, so it will be hard to see on GitHub's dark theme. If that matters, add a light variant and use a `<picture>` element with `prefers-color-scheme`.
- **Acceptance criteria:** I ticked the ones backed by unit tests plus a real-system check:
  - `pmset` shows both assertion types under `Awake: …`, and they disappear on release and after `kill -9`. I checked this with the real `PowerAssertion` class.
  - A quitting app no longer counts as running when the quit notification arrives.
  - Your confirmed hand checks for Milestones 2 and 6.
- **Checked by hand by you:** menu bar tinting in light and dark mode, and the battery cut-off on a real unplug. All acceptance criteria are now ticked.

