# KeyFlip

Open-source alternative to Punto Switcher. Converts text typed in the wrong keyboard layout — `Ghbdtn` → `Привет`.

## Features (v0.1)

- Select mistyped text and press **Option (⌥)** to convert between English (QWERTY) and Russian (ЙЦУКЕН)
- Menu bar app — no Dock icon
- Works via Accessibility API with clipboard fallback

## Quick start (macOS)

1. Open `apps/macos/KeyFlip.xcodeproj` in Xcode 15+ (or run `./apps/macos/build_app.sh`)
2. Build and run (⌘R)
3. Grant permissions when prompted:
   - **Accessibility** — read/replace selected text
   - **Input Monitoring** — detect the Option hotkey
4. Select mistyped text in any app and press **Option**

## Usage

```
Ghbdtn     →  Привет
Привет     →  Ghbdtn
Ghbdtn, vbh!  →  Привет, мир!
```

## Project structure

```
keyflip/
├── crates/layout-core/   # Rust conversion library (QWERTY ↔ ЙЦУКЕН)
├── apps/macos/           # macOS menu bar app (Swift)
└── .github/workflows/    # CI
```

## Development

### Rust core

```bash
cargo test
```

### macOS app

Requires macOS 13+ and Xcode. See [apps/macos/README.md](apps/macos/README.md).

## Roadmap

| Version | Feature |
|---------|---------|
| v0.1 | Hotkey + selected text (macOS) |
| v0.2 | Convert last typed word without selection |
| v0.3 | Auto-correct on space + dictionary |
| v0.4 | Linux |
| v0.5 | Windows |

## License

MIT — see [LICENSE](LICENSE).
