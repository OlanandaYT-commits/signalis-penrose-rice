# Penrose shell (Quickshell), beta

A custom [Quickshell](https://quickshell.org) shell for the Penrose rice, meant to replace Noctalia piece by piece. Written for Quickshell 0.3 and Niri 26.04. Visual style: "Протокол" for the bar and launcher, "Досье" for the lock screen.

Pieces so far:

- **Bar** on every screen: logo (system menu), Niri workspaces, tray, keyboard layout, sound, CPU, memory, battery, clock.
- **Launcher**: a full-width sheet under the bar with search, six pinned apps (Alt+1…6) and recent folders.
- **Lock screen**: a personnel-file card with PAM password check and the EN/RU layout. It runs as its own process (`lock.qml`) with auto-lock after 5 minutes and screens off after 10, so a bar crash cannot break it.
- **Sound and brightness level** that pops up at the bottom for 1.5 s after a change.
- **Session menu**: lock, sleep, log out, restart, shut down. The last three ask once more.
- **Administrator password window** (polkit agent).
- **Key cheatsheet**: a drawn keyboard with your niri binds, per modifier layer.
- **Music** in the bar (MPRIS): what plays, with a card for previous / play / next and the player choice.
- **Quick panel**: Wi-Fi, Bluetooth, microphone and "do not disturb" switches, sound and brightness sliders, Bluetooth devices.
- **Clipboard history** (cliphist): search, filters, preview, pinned texts, Enter pastes into the window you came from. Mod+V opens it.
- **System menu** behind the logo, like the Start or Apple menu: pinned apps, all apps, recent folders, settings, colour theme, "About this computer" and the session. Right click on the logo opens the window overview.
- **Caps Lock warning** on the lock screen.
- **Calendar** from the clock (left click; right click still toggles seconds), month by month.
- **Low battery warning** at 20%, 10% and 5% as an urgent notification; no sound, nothing blinks.
- **Night mode** in the quick panel (Off, Soft 4500 K, Warm 3500 K), by hand, no schedule. Needs `wlsunset` or `gammastep`.
- **Notifications**: cards under the bar, top right, and a list behind the bell in the bar with "do not disturb" and "clear all". Urgent ones stay until closed and come through "do not disturb".

- **Settings window**: switches and choices for the look, bar parts, clipboard, do not disturb, power and lock, saved live in `~/.config/penrose/settings.json`.

Nothing blinks or moves on its own. Animations only answer your actions; set `PENROSE_REDUCE_MOTION=1` to turn them off.

## Try it next to Noctalia

```bash
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
mkdir -p "$cfg/quickshell"
ln -s "$PWD/quickshell/penrose" "$cfg/quickshell/penrose"
qs -c penrose                                # bar, launcher, menus
qs -p "$cfg/quickshell/penrose/lock.qml"     # lock and auto-lock
```

Hide the Noctalia bar while testing, or both bars reserve space. Test the lock screen in a nested niri session first. Only one polkit agent can run at a time, so turn off Noctalia's before relying on this one. Brightness needs `brightnessctl`, Bluetooth needs BlueZ, music needs a player with MPRIS (most do).

To start both at login and use Penrose instead of Noctalia, add to your niri config:

```kdl
spawn-at-startup "qs" "-c" "penrose"
spawn-at-startup "qs" "-p" "/home/YOU/.config/quickshell/penrose/lock.qml"

binds {
    Mod+Space repeat=false { spawn "qs" "-c" "penrose" "ipc" "call" "launcher" "toggle"; }
    Mod+Alt+L repeat=false allow-inhibiting=false { spawn "qs" "-p" "/home/YOU/.config/quickshell/penrose/lock.qml" "ipc" "call" "lock" "lock"; }
    Mod+Shift+P repeat=false hotkey-overlay-title="Session menu" { spawn "qs" "-c" "penrose" "ipc" "call" "power" "toggle"; }
    Mod+F1 repeat=false hotkey-overlay-title="Key cheatsheet" { spawn "qs" "-c" "penrose" "ipc" "call" "keys" "toggle"; }
    XF86MonBrightnessUp allow-when-locked=true { spawn "qs" "-c" "penrose" "ipc" "call" "osd" "brightnessUp"; }
    XF86MonBrightnessDown allow-when-locked=true { spawn "qs" "-c" "penrose" "ipc" "call" "osd" "brightnessDown"; }
}
```

Replace `/home/YOU` with your home folder (niri does not expand `~` in arguments). Sound keys can stay on `wpctl`: the level pops up on its own when PipeWire volume changes.

The lock process also locks before the computer sleeps (lid closed, `systemctl suspend`, the session menu) and on `loginctl lock-session`. It holds a logind sleep-delay lock and lets go only once every screen shows the lock. This needs `gdbus` (glib2). Noctalia's lock screen does the same on its own, so only run one of them; `PENROSE_LOCK_ON_SLEEP=off` turns it off here.

If the lock process dies while the screen is locked, niri keeps the screen locked and blank. Switch to a TTY (Ctrl+Alt+F2), log in and run the `qs -p … lock.qml` command again.

## Turn it on in place of the Noctalia bar

`./penrose-shell.sh on` (or `./install.sh --shell` from the top of the repo) copies the shell to `~/.config/quickshell/penrose`, hides the Noctalia bar and its sound/brightness popup, starts the Penrose bar with niri and sets the Penrose wallpaper. Noctalia keeps the lock screen, its launcher and the password window; notifications move to Penrose. `penrose-shell off` puts everything back, `penrose-shell remove` also deletes the installed copy.

## Notifications

Only one program can show notifications. With `PENROSE_NOTIFICATIONS=on` the bar takes that job; `penrose-shell on` sets it and switches Noctalia's off (`notification.enable_daemon = false`), `penrose-shell off` gives it back. `PENROSE_NOTIFICATIONS=off penrose-shell on` keeps Noctalia's notifications.

- A card hides after the app's timeout (6 s if the app gives none) and waits while the pointer is on it. Left click runs the app's main action, right click or × dismisses it.
- Everything not dismissed stays in the list behind the bell. Left click on the bell opens it, right click switches "do not disturb".
- Text is shown as plain text; links and markup from apps are not rendered.
- `qs -c penrose ipc call notifications toggleDnd`, `clear` and `dismissLatest` for key binds.

## Clipboard history

Needs `cliphist` and `wl-clipboard` (`sudo pacman -S cliphist wl-clipboard`), and `wtype` to paste by itself. The bar feeds cliphist with everything copied (text and pictures); passwords from password managers are skipped. `PENROSE_CLIPBOARD=off penrose-shell on` turns the history off. The history stays between sessions and is kept under 2 GB: past that, the oldest entries go first (pinned texts stay). `PENROSE_CLIPBOARD_LIMIT_GB=3 penrose-shell on` sets another limit.

`penrose-shell on` binds **Mod+V** to it (the bind lives in `penrose-shell.kdl`, `penrose-shell off` gives your old Mod+V back), or run `qs -c penrose ipc call clipboard toggle`.

| Key | Does |
|---|---|
| typing | search |
| Tab, Shift+Tab | All / Text / Links / Pictures |
| ↑ ↓, PageUp, PageDown | choose |
| Enter, click | paste into the window you came from (Ctrl+Shift+V in terminals) |
| Shift+Enter | only copy |
| Alt+1…9 | paste that row |
| Ctrl+P, right click | pin or unpin a text; pinned texts stay at the top and survive "Clear history" |
| Delete | remove |
| Esc | close |

The session menu's **Sleep** locks first with whichever lock screen runs (Penrose, then Noctalia, then logind) and does not sleep at all if none of them answers.

## Settings

- Colours are read live from `$cfg/noctalia/palettes/<name>.json`, where `<name>` is Noctalia's custom colour scheme (Penrose by default). The system menu's **Colour theme** switches the bar and Noctalia together. `PENROSE_PALETTE=/path/to/file.json` picks a fixed file. Built-in defaults are used when it is missing.
- Tray and app icons use the Papirus-Dark icon theme when it is installed (then breeze, Adwaita). `PENROSE_ICON_THEME=name penrose-shell on` picks another.
- The top-left hot corner of niri is off (`gestures { hot-corners { off } }` in `penrose.kdl`); the logo there opens the system menu instead.
- Language follows the system locale. `PENROSE_LANG=ru` or `PENROSE_LANG=en` forces one.
- Pinned apps, the lock card text and the avatar (`~/.face`) are in `config/Profile.qml`.
- The lock screen checks passwords with PAM service `login`.
- `PENROSE_LOCK_AFTER` and `PENROSE_SCREEN_OFF_AFTER` set the idle times in seconds (`0` turns one off).

## Layout

| Path | Purpose |
| --- | --- |
| `shell.qml` | Entry point |
| `config/` | Theme (palette, fonts, sizes), strings in ru/en, personal profile |
| `services/` | Niri state, key binds from the niri config, CPU and memory, brightness, apps, recent folders, session actions, lock state |
| `bar/` | Bar and its widgets |
| `lock.qml` | Second entry point: lock screen and idle handling |
| `launcher/` | Launcher |
| `lock/` | Lock screen |
| `osd/` | Sound and brightness level |
| `power/` | Session menu |
| `polkit/` | Administrator password window |
| `keys/` | Key cheatsheet |
| `clipboard/` | Clipboard history window |
| `alerts/` | Low battery warning |
| `notifications/` | Notification cards (the list lives in `popups/`, the daemon in `services/Notifications.qml`) |
| `assets/` | Logo and lock screen wallpaper |
| `bin/` | Helper scripts: `penrose-session` (lock, sleep), `penrose-logind-watch` (sleep events for the lock), `penrose-wifi-connect` |

## Controls

- Workspaces: click to focus, wheel to move up and down.
- Music: left click opens the player card, middle click plays or pauses, the wheel switches tracks. The title is cut to fit; nothing scrolls.
- Quick panel (sliders icon): click opens it.
- Notifications bell: left click opens the list, right click switches "do not disturb".
- Clock: left click opens the calendar, right click toggles seconds.
- Keyboard layout: click switches to the next layout.
- Tray: left click activates, right click opens the menu, middle click is the secondary action.
- Sound: wheel ±5 %, left click opens output and microphone sliders (and the output device), right click the per-app volume mixer, middle click mutes.
- Processor and memory: left click lists the programs using the most, right click shows a 3-minute graph.
- Battery: click shows time left and the power mode switch (power-profiles-daemon).
- Wi-Fi: click lists networks; click one to connect, a password line appears for new secured networks (NetworkManager / nmcli). The password goes to `nmcli` through a private temporary file, never on a command line where other programs could read it. WEP and enterprise (802.1X) networks are not supported yet.
- Popups close on Esc or a click elsewhere. `qs -c penrose ipc call popup toggle <battery|cpu|cpuGraph|memory|memoryGraph|sound|mixer|wifi>` opens one from a key bind.
- Launcher: type to search, arrows to select, Enter to open, Alt+1…6 for pinned apps, Esc to close.
- Session menu: a letter (L, S, E, R, P) or arrows and Enter; Esc goes back.
- Key cheatsheet: point at a key to see its binds, ← → or 1…5 switch the modifier layer.

## Ideas and credits

Some features follow ideas from other SIGNALIS desktop projects: the drawn key cheatsheet and the power menu from [kasasagi-os](https://github.com/wgibs0n/kasasagi-os); the OSD, the polkit window and the separate lock process with auto-lock from [signalis-shell](https://github.com/anna-oake/nixos-config/tree/main/packages/signalis-shell) by anna-oake. No code, assets or fonts were copied; everything here is written from scratch. See [CREDITS.md](../../CREDITS.md).

## Settings

Open the window with `qs -c penrose ipc call settings toggle` (the same command works as a key bind, for example `Mod+Comma { spawn "qs" "-c" "penrose" "ipc" "call" "settings" "toggle"; }` in Niri's config.kdl). Menus open it with `Settings.windowOpen = true`.

Every change is written at once to `~/.config/penrose/settings.json` and applied by the running shell and the lock process without a restart; editing the file by hand works the same. Missing keys use their defaults (`services/Settings.qml`), `reset` in "About" empties the file.

The old variables still work and win over the file: `PENROSE_CLIPBOARD=off`, `PENROSE_OSD=off`, `PENROSE_POLKIT=off`, `PENROSE_REDUCE_MOTION=1`, `PENROSE_LANG`, `PENROSE_LOCK_AFTER`, `PENROSE_SCREEN_OFF_AFTER` (seconds) and `PENROSE_LOCK_ON_SLEEP=off`. A setting held by one is shown locked in the window with the variable's name.

Settings marked "soon" in the window are saved but nothing reads them yet: theme, pixel mode, night mode, clipboard size and the screenshot options wait for the pull requests that add those features. Code reads a setting with `Settings.value("section.name")`.

## Colour profiles

Five profiles: Penrose (default, unchanged), Medbay (cold teal), Amber (CRT terminal), Poster (light, cream and red) and Frost (light, cold grey-white). Red is the accent in all of them and still means only "current or selected". Switch in the quick panel, the logo menu («Цветовая тема») or the settings window; the bar, the lock screen and the wallpaper change at once, and kitty, btop, GTK and Qt programs follow if `themes/apply.sh install` was run. Colours live in `tools/profiles.py`; `tools/build-themes.py` checks contrast (text 4.5:1 or more, main text 7:1) and writes `config/Profiles.qml`, `themes/<profile>/` and `noctalia/palettes/`; `tools/build-wallpapers.py` recolours the wallpapers. Preview: `docs/profiles-preview.png`.
