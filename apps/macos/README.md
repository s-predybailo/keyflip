# KeyFlip for macOS

Native menu bar app that converts selected text between US QWERTY and Russian ЙЦУКЕН layouts.

## Requirements

- macOS 13 (Ventura) or later
- Xcode 15+

## Build

### Xcode

1. Open `KeyFlip.xcodeproj`
2. Select the **KeyFlip** scheme
3. Product → Run (⌘R)

### Command line

```bash
chmod +x build_app.sh
./build_app.sh
```

Output: `build/KeyFlip.app`

## Permissions

On first launch KeyFlip requests:

| Permission | Why |
|------------|-----|
| Accessibility | Read and replace selected text via AX API |
| Input Monitoring | Listen for Option (⌥) hotkey globally |

Use the menu bar item → **Open … Settings** if permissions were denied.

## How it works

1. **Option released** (without other keys) triggers conversion
2. Try **Accessibility API** — replace `kAXSelectedTextAttribute` directly
3. Fallback: simulate ⌘C → convert → ⌘V, restoring clipboard
4. Conversion logic mirrors `crates/layout-core` (Swift port in `LayoutConverter.swift`)

Synthetic keyboard events are tagged so the hotkey monitor ignores them.

## Distribution

The app is not sandboxed (required for global hotkeys). Distribute as a signed `.dmg` outside the Mac App Store.

## Hotkey behavior

Default trigger: **Option (⌥) release** — same UX as Punto Switcher.

If Option is held while pressing another key, conversion is skipped (Option shortcuts in other apps).
