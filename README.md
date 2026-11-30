# Awake

Awake is a small macOS menu bar app that keeps your Mac (and optionally the display) awake: for a set time, until a set time, while a specific app is running, or until you turn it off. It's a native replacement for running `caffeinate` in Terminal.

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
