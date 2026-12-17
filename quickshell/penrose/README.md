# Penrose shell (Quickshell), beta

A custom [Quickshell](https://quickshell.org) shell for the Penrose rice, meant to replace Noctalia piece by piece. Written for Quickshell 0.3 and Niri 26.04. Visual style: "Протокол" for the bar and launcher, "Досье" for the lock screen.

Pieces so far:

- **Bar** on every screen: logo, Niri workspaces, tray, keyboard layout, sound, CPU, memory, battery, clock.
- **Launcher**: a full-width sheet under the bar with search, six pinned apps (Alt+1…6) and recent folders.
- **Lock screen**: a personnel-file card with PAM password check and the EN/RU layout.

Nothing blinks or moves on its own. Animations only answer your actions; set `PENROSE_REDUCE_MOTION=1` to turn them off.

## Try it next to Noctalia

```bash
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
mkdir -p "$cfg/quickshell"
ln -s "$PWD/quickshell/penrose" "$cfg/quickshell/penrose"
qs -c penrose
```

Hide the Noctalia bar while testing, or both bars reserve space. Test the lock screen in a nested niri session first.

To use the launcher and lock from Penrose instead of Noctalia, change these Niri binds:

```kdl
Mod+Space repeat=false { spawn "qs" "-c" "penrose" "ipc" "call" "launcher" "toggle"; }
Mod+Alt+L repeat=false allow-inhibiting=false { spawn "qs" "-c" "penrose" "ipc" "call" "lock" "lock"; }
```

## Settings

- Colours are read live from `$cfg/noctalia/palettes/Penrose.json` (installed by the main README). `PENROSE_PALETTE=/path/to/Penrose.json` picks another file. Built-in defaults are used when it is missing.
- Language follows the system locale. `PENROSE_LANG=ru` or `PENROSE_LANG=en` forces one.
- Pinned apps, the lock card text and the avatar (`~/.face`) are in `config/Profile.qml`.
- The lock screen checks passwords with PAM service `login`.

## Layout

| Path | Purpose |
| --- | --- |
| `shell.qml` | Entry point |
| `config/` | Theme (palette, fonts, sizes), strings in ru/en, personal profile |
| `services/` | Niri state from `niri msg --json event-stream`, CPU and memory, apps, recent folders, lock state |
| `bar/` | Bar and its widgets |
| `launcher/` | Launcher |
| `lock/` | Lock screen |
| `assets/` | Logo and lock screen wallpaper |

## Controls

- Workspaces: click to focus, wheel to move up and down.
- Clock: click toggles seconds.
- Keyboard layout: click switches to the next layout.
- Tray: left click activates, right click opens the menu, middle click is the secondary action.
- Sound: wheel ±5 %, left click mutes, right click opens `pavucontrol`.
- Launcher: type to search, arrows to select, Enter to open, Alt+1…6 for pinned apps, Esc to close.
