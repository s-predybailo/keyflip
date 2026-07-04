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

## Troubleshooting

### Option does nothing

1. Open the KeyFlip menu bar item — it should say **"KeyFlip is active"**. If it says **"Monitoring failed to start"**, quit KeyFlip completely (⌘Q from menu) and reopen it after granting permissions.
2. In **System Settings → Privacy & Security**, enable KeyFlip for both **Accessibility** and **Input Monitoring**.
3. After granting permissions, macOS often requires an **app restart** — the event tap cannot start until then.
4. Select mistyped text **before** pressing Option (e.g. highlight `Ghbdtn`, then tap ⌥ once).
5. Open **Console.app**, filter by `KeyFlip`, and look for log lines when pressing Option.

### Permissions granted but still inactive

Menu bar apps do not always receive focus when you return from System Settings. KeyFlip polls every 1.5 s automatically; you can also click **Refresh permissions** in the menu.
