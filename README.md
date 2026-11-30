<p align="center">
  <img src="Design/Bean-Logo.svg" width="128" height="128" alt="Awake logo: a coffee bean">
</p>

# Awake

Awake is a small macOS menu bar app that keeps your Mac (and optionally the display) awake: for a set time, until a set time, while a specific app is running, or until you turn it off. It's a native replacement for running `caffeinate` in Terminal.

<!-- TODO: add a screenshot of the popover, e.g. Design/Screenshot.png -->
<p align="center"><em>Screenshot coming soon.</em></p>

## Features

- **One click:** 15 min, 30 min, 1 h, 2 h, 4 h, or indefinitely.
- **Until a time:** stay awake until, say, 17:30 (rolls to tomorrow if that's passed).
- **While an app runs:** turns off when the app you pick quits.
- **Keep display on**, or just keep the system awake and let the screen sleep.
- **Time left in the menu bar** (`47m`, `1h 12m`, `∞`), plus **+15m** to extend.
- **Battery safety:** turns off below 10, 20 or 30% on battery power.
- **Global hotkey** to toggle it from anywhere.
- **Notifications** when it turns off by itself.
- **Launch at login.** Always starts Off, so it never keeps your Mac awake by surprise.

Closing the lid on battery (without an external display) will still sleep your Mac. macOS doesn't allow apps to prevent that.

## Requirements

- macOS 26 or later
- Xcode 26 or later
- [Homebrew](https://brew.sh)

No Apple Developer account is needed. The app is signed ad hoc ("Sign to Run Locally"), and because you build it yourself, Gatekeeper doesn't block it.

## Build from source

```sh
git clone https://github.com/<you>/awake.git
cd awake
brew install xcodegen
make run
```

`make run` builds a debug copy and launches it. Look for the coffee bean in the menu bar; Awake has no Dock icon.

To keep it, copy it to `/Applications` (launch at login works best from there):

```sh
make install
```

## Development

| Command | What it does |
|---|---|
| `make gen` | Regenerate `Awake.xcodeproj` from `project.yml` |
| `make build` | Debug build |
| `make run` | Build, quit any running copy, launch |
| `make test` | Unit tests |
| `make lsp` | Set up `xcode-build-server` for SourceKit-LSP in VS Code (`brew install xcode-build-server`) |
| `make clean` | Remove build output and the generated project |

The Xcode project is generated, so don't edit or commit `Awake.xcodeproj`; change `project.yml` instead.

## Licence

MIT. See [LICENSE](LICENSE).
