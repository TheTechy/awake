# Awake — spec

## Summary

Awake is a macOS menu bar app that keeps the Mac (and optionally the display) awake for a set time, until a set time, while a specific app runs, or until you turn it off. It's a native replacement for running `caffeinate` in Terminal.

## Goals

- One click to keep the Mac awake for a common duration.
- Always obvious from the menu bar whether it's active and how long is left.
- Never leaves the Mac awake by accident (expiry, battery safety, no surprise resume after restart).

## Non-goals

- Preventing sleep when the lid is closed on battery without an external display. macOS doesn't allow it through public APIs. State this in the popover help text.
- Scheduling (for example "every weekday 9–17"). Maybe later.

## User stories

1. As a developer running a long build, I click **1 hour** so my Mac won't sleep, and it turns off by itself afterwards.
2. During a presentation, I choose **Indefinitely** with **Keep display on** so the screen doesn't dim, and turn it off myself when I'm done.
3. I want my Mac awake until I leave the office, so I choose **Until 17:30**.
4. While a big download runs, I choose **While app is running → Transmission**, and it switches off when that app quits.
5. I press a global hotkey to toggle it without opening the menu.
6. On battery, it switches off automatically below 20% so I don't end up with a flat battery.

## Features

### Modes

| Mode | Behaviour |
|---|---|
| Off | No assertion held |
| For duration | 15 min, 30 min, 1 h, 2 h, 4 h, or custom minutes. Ends at `start + duration` |
| Until time | Pick a clock time today (or tomorrow if it's already passed). Ends then |
| Indefinitely | Stays on until the user turns it off |
| While app is running | Pick from currently running regular apps (icon plus name). Ends when that app quits. If the app isn't running when chosen, refuse and say why |

### What it keeps awake

- **Keep display on** toggle (default **on**).
  - On: assertion type `kIOPMAssertionTypePreventUserIdleDisplaySleep`. This also prevents idle system sleep.
  - Off: `kIOPMAssertionTypePreventUserIdleSystemSleep`. The display may sleep, but the system stays awake.
- Changing the toggle while active swaps the assertion straight away.
- Assertion name: `"Awake: <mode description>"`, so it reads clearly in `pmset -g assertions`.

### Battery safety

- Setting: **Turn off when battery is below N%** (default 20%, options Off/10/20/30). It applies only when on battery power.
- Check every 60 s using IOKit power source info (`IOPSCopyPowerSourcesInfo`, `kIOPSCurrentCapacityKey`, `kIOPSPowerSourceStateKey`).
- On an automatic turn-off, post a notification: "Awake turned off: battery at 19%".

### Menu bar label

- Off: `BeanOff` (outline coffee bean) from the asset catalogue.
- On: `BeanOn` (solid coffee bean with the crease cut out).
- Both are template images (see Branding), so macOS tints them for light mode, dark mode and tinted menu bars. Use `Image("BeanOff")` / `Image("BeanOn")` in the `MenuBarExtra` label. Don't hard-code colours.
- Optional setting **Show time remaining in menu bar** (default on): shows `47m` or `1h 12m` next to the icon for timed modes, and `∞` for indefinite. Update once a minute, plus at the last-minute boundary.

### Popover

A `MenuBarExtra` with `.menuBarExtraStyle(.window)`. Native macOS look: rounded rows, clear headings, monospaced secondary text for times.

```
Awake                                   ● On · 47m left
─────────────────────────────────────────────────────
[ big toggle row: "Keep awake" ]       [On/Off switch]
  Ends 18:42 · Display on
─────────────────────────────────────────────────────
Quick:  15m   30m   1h   2h   4h   ∞
Until…            [time picker]  Start
While app runs…   [app picker ▾] Start
─────────────────────────────────────────────────────
☑ Keep display on
─────────────────────────────────────────────────────
Closing the lid on battery will still sleep your Mac.
Settings…                                   Quit Awake
```

- The big toggle starts the **default mode** from Settings (default: Indefinitely), or stops the current one.
- Choosing a quick duration while already active **replaces** the current mode (it doesn't add to it).
- **+15m** button when a timed mode is active: extends the end time.

### Global hotkey

- `toggleAwake` (no default; the user sets it in Settings). Toggling on uses the default mode.

### Settings window

- Launch at login (`LaunchAtLogin` helper over `SMAppService.mainApp`)
- Default mode for toggle/hotkey: Indefinitely / 30m / 1h / 2h
- Show time remaining in menu bar
- Battery cut-off: Off / 10 / 20 / 30%
- Notify when Awake ends (default on)
- Hotkey recorder (`KeyboardShortcuts.Recorder`)

### Persistence and restart

- Settings in `UserDefaults` (`@AppStorage`).
- The active mode is **not** restored after quitting or rebooting. The app always starts Off. This is safer and avoids surprises.

### Notifications

- `UserNotifications`. Request permission the first time a notification-worthy event happens, not at launch.
- Events: timed mode ended, watched app quit, battery cut-off.

## Branding

The logo is a monochrome coffee bean with an S-shaped crease (Concept A). The bean is tilted 35° and drawn on a 24 × 24 grid.

| File | Use |
|---|---|
| `Sources/Resources/Assets.xcassets/BeanOff.imageset/BeanOff.svg` | Menu bar, off. 18 pt, black outline on transparent |
| `Sources/Resources/Assets.xcassets/BeanOn.imageset/BeanOn.svg` | Menu bar, on. 18 pt, solid black with the crease cut out |
| `Design/AppIcon-Foreground.svg` | App icon foreground layer for Icon Composer (white bean, transparent, 1024 × 1024) |
| `Design/AppIcon-Espresso.svg` | Flattened app icon preview: cream bean on espresso `#1C1917` |
| `Design/AppIcon-Crema.svg` | Flattened app icon preview: espresso bean on crema `#F4EFE8` |
| `Design/Bean-Logo.svg` | Standalone logo for the README and GitHub social preview |

- Both `BeanOff` and `BeanOn` image sets already have `Contents.json` set to **Render As: Template Image** and **Preserve Vector Data**. Don't change those settings, and don't add PNG versions.
- Colours: espresso `#1C1917`, crema `#F4EFE8`, cream bean `#EFE6DA`. The app has no other brand colours. The popover uses system colours.
- **App icon:** build `AppIcon.icon` in Icon Composer (comes with Xcode 26+). Use `AppIcon-Foreground.svg` as the single foreground layer on an espresso background, and let Icon Composer handle the glass, dark and tinted variants. Reference it from `project.yml` with `ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon`. Until that's done, the app runs with the default icon, which is fine because Awake has no Dock icon.
- The `Design/` folder is source artwork only. It isn't part of the build target.

## Architecture

```
AwakeApp (scenes: MenuBarExtra, Settings)
 ├─ AwakeController  @MainActor @Observable
 │    ├─ mode: AwakeMode            (.off | .duration(end:) | .until(end:) | .indefinite | .whileRunning(bundleID, name))
 │    ├─ keepDisplayOn: Bool
 │    ├─ remaining: Duration?       (derived from end date and clock)
 │    ├─ start(_ request: AwakeRequest), stop(reason:), extend(by:)
 │    ├─ uses PowerAssertionProviding     (IOKit wrapper; fake in tests)
 │    ├─ uses BatteryMonitoring           (IOKit power sources; fake in tests)
 │    ├─ uses AppTerminationWatching      (NSWorkspace.didTerminateApplicationNotification)
 │    ├─ uses Notifier                    (UserNotifications; fake in tests)
 │    └─ uses a Clock / now() closure + a single Task that sleeps until the next tick or the end
 ├─ LaunchAtLogin                    wraps SMAppService.mainApp: isEnabled, setEnabled(_:), status
 └─ AppLog                           Logger factory: AppLog.logger(for: Self.self)
```

- Only **one** assertion is held at a time. Starting a new mode releases the old one first.
- Use one scheduler `Task` that's cancelled and re-created whenever the mode changes. It wakes at whichever comes first: the end time or the next label-refresh minute.
- Handle system wake (`NSWorkspace.didWakeNotification`): if the end time passed while asleep, stop immediately.

### Source layout

```
Sources/
├── AwakeApp.swift            // @main, scenes only
├── Info.plist                // generated by XcodeGen
├── Awake.entitlements
├── Resources/
│   └── Assets.xcassets       // BeanOff, BeanOn (template images); AppIcon later
├── Models/                   // AwakeMode, AwakeRequest, AwakeController, LabelFormatter
├── Services/                 // PowerAssertion, BatteryMonitor, AppTerminationWatcher, Notifier, LaunchAtLogin, AppLog
└── Views/                    // PopoverView, SettingsView, components
Tests/
Design/                       // source artwork (not built)
```

## Acceptance criteria

- [ ] With **1h** chosen, `pmset -g assertions` lists an `Awake:` assertion of the right type. It disappears within 2 s of the end time, or of switching off.
- [ ] **Until time** ends at the chosen time, and a time already past today rolls to tomorrow.
- [ ] **Indefinitely** stays on until switched off from the popover or the hotkey.
- [ ] Toggling **Keep display on** while active swaps the assertion type (visible in `pmset`).
- [ ] **While app is running** ends within 2 s of that app quitting.
- [ ] Quitting Awake while active removes the assertion (OS behaviour, verified once).
- [ ] The label shows the outline bean when off and the solid bean when on, tinted correctly in light and dark mode, plus the correct remaining time. The countdown never goes negative.
- [ ] The battery cut-off triggers on battery below the threshold and never triggers on AC power.
- [ ] Unit tests cover: mode transitions, extend, until-time rolling to tomorrow, end-after-sleep, battery cut-off rule, label formatting.
