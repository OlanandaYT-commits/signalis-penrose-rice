# Penrose shell (Quickshell) — work in progress

A custom [Quickshell](https://quickshell.org) shell for the Penrose rice, meant to replace Noctalia piece by piece. Written for Quickshell 0.3 and Niri 26.04.

Current pieces: a top bar on every screen with Niri workspaces, the focused window, a clock, the keyboard layout, the system tray, PipeWire volume and UPower battery.

## Try it next to Noctalia

```bash
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
mkdir -p "$cfg/quickshell"
ln -s "$PWD/quickshell/penrose" "$cfg/quickshell/penrose"
qs -c penrose
```

Hide the Noctalia bar while testing, or both bars reserve space. Colours are read live from `$cfg/noctalia/palettes/Penrose.json` (installed by the main README). Set `PENROSE_PALETTE=/path/to/Penrose.json` to use another file. Built-in defaults are used when the file is missing.

## Layout

| Path | Purpose |
| --- | --- |
| `shell.qml` | Entry point, one `Bar` per screen |
| `config/Theme.qml` | Palette, fonts, sizes, motion |
| `services/Niri.qml` | Niri state from `niri msg --json event-stream` |
| `bar/` | Bar and its widgets |

## Controls

- Workspaces: click to focus, wheel to move up and down.
- Clock: hover shows the date, click toggles seconds.
- Keyboard layout: click switches to the next layout (hidden with a single layout).
- Tray: left click activates, right click opens the menu, middle click is the secondary action.
- Volume: wheel ±5 %, left click mutes, right click opens `pavucontrol`.
- Battery: hidden without a laptop battery, red below 20 %.
