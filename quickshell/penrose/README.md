# Penrose shell (Quickshell) 1.0

A custom [Quickshell](https://quickshell.org) shell for the Penrose rice, meant to replace Noctalia piece by piece. Written for Quickshell 0.3 and Niri 26.04. Visual style: "Протокол" for the bar and launcher, "Досье" for the lock screen.

Pieces so far:

- **Bar** on every screen: logo (system menu), Niri workspaces, tray, keyboard layout, sound, CPU, memory, battery, clock.
- **Launcher**: a full-width sheet under the bar with search, six pinned apps (Alt+1…6) and recent folders. Search also has a calculator (`2+2*3`, `sqrt(16)`, decimal comma works; Enter copies the answer), emoji and symbols by Russian or English words (`:` shows emoji only; Enter copies), and open windows (Enter switches to one). Copying needs `wl-clipboard`.
- **Lock screen**: an access pass card in the SIGNALIS style, by default Ariane Yeong's (the game's pilot of the Penrose-512) with a drawn silhouette, or a plain card with your login name; your own picture can go in `lock.picture` (see [docs/lore.md](../../docs/lore.md)) with PAM password check and the EN/RU layout. It runs as its own process (`lock.qml`) with auto-lock after 5 minutes and screens off after 10, so a bar crash cannot break it.
- **Sound and brightness level** that pops up at the bottom for 1.5 s after a change.
- **Session menu**: lock, sleep, log out, restart, shut down. The last three ask once more.
- **Administrator password window** (polkit agent).
- **Key cheatsheet**: a drawn keyboard with your niri binds, per modifier layer.
- **Music** in the bar (MPRIS): what plays, with a card for previous / play / next and the player choice.
- **Quick panel**: Wi-Fi, Bluetooth, microphone and "do not disturb" switches, sound and brightness sliders, Bluetooth devices.
- **Clipboard history** (cliphist): search, filters, preview, pinned texts, Enter pastes into the window you came from. Mod+V opens it.
- **System menu** behind the logo, like the Start or Apple menu: pinned apps, all apps, recent folders, settings, colour theme, "About this computer" and the session. Right click on the logo opens the window overview.
- **Caps Lock warning** on the lock screen.
- **Screenshots**: area, window or whole screen, with a choice of selection look, a loupe, a delay timer, marks (arrow, box, pen, marker, text, numbers, pixelate, black out), copy and save, **text recognition** (Russian and English), **QR code reading** and pinning a picture on top of other windows. See below.
- **Calendar** from the clock (left click; right click still toggles seconds), month by month.
- **Low battery warning** at 20%, 10% and 5% as an urgent notification; no sound, nothing blinks.
- **Night mode** in the quick panel (Off, Soft 4500 K, Warm 3500 K), by hand, no schedule. Needs `wlsunset` or `gammastep`.
- **Notifications**: cards under the bar, top right, and a list behind the bell in the bar with "do not disturb" and "clear all". Urgent ones stay until closed and come through "do not disturb".

- **Focus and game mode** in the quick panel. Focus keeps notifications silent and shows a work timer on the bar (25 or 50 minutes, or open-ended). Game mode also turns off Penrose animations, desktop widgets and menu sounds. Urgent notifications (such as low battery) always show, and turning a mode off puts everything back. Right click the sign on the bar to end it. Keys `Mod+Alt+F` and `Mod+Alt+G` if they are free.
- **Menu sounds**: quiet clicks, off by default (Settings, Sound). Synthesised by `tools/build-sounds.py`, nothing from the game. Need `pw-play` (PipeWire) or `paplay`.
- **Settings window**: switches and choices for the look, bar parts, clipboard, do not disturb, power and lock, saved live in `~/.config/penrose/settings.json`.
- **Plugins and market**: widgets for the bar or the desktop written by anyone, installed with one click from the logo menu (Plugins). Every plugin shows its author, source and rights, and is pinned to a checked version. How to write one: [docs/plugins.md](../../docs/plugins.md).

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

`./penrose-shell.sh on` (or `./install.sh --shell` from the top of the repo) copies the shell to `~/.config/quickshell/penrose`, hides the Noctalia bar and its sound/brightness popup, starts the Penrose bar with niri and sets the Penrose wallpaper. Noctalia keeps the lock screen, its launcher and the password window; notifications move to Penrose. It also adds keys you have free: Mod+F1 (cheatsheet), Mod+Alt+Tab (window list), Mod+Alt+F and Mod+Alt+G (focus, game mode), Mod+Print and friends (screenshots). `penrose-shell off` puts everything back, `penrose-shell remove` also deletes the installed copy.

## Without Noctalia

`penrose-shell noctalia off` lets Penrose do the rest too: the lock screen (also before sleep and when the lid closes), the launcher, the session menu, the password window and the wallpaper. Noctalia stops and no longer starts with niri.

- First the Penrose lock screen is started; Noctalia only stops once it answers. If it does not, nothing changes.
- `config.kdl` is copied to `~/.local/state/signalis-penrose/config.kdl.before-noctalia-off`; the only change in it is the `spawn-at-startup "noctalia"` line, which is commented out.
- Keys that started Noctalia actions are pointed at Penrose in `penrose-shell.kdl` with their own options: launcher, lock, session menu, settings, clipboard, screenshots, light/dark theme, sound, microphone, music (`playerctl`) and brightness. Keys with no Penrose counterpart (wallpaper panel) stay as they are.
- Closing the lid locks and then sleeps (`penrose-session suspend`), but only when the old lid action went through Noctalia.
- The colour theme picked in the logo menu is remembered in `~/.local/state/signalis-penrose/palette`.

`penrose-shell noctalia on` brings Noctalia back exactly as before; `penrose-shell off` does that too.

If the lock screen ever fails while locked, niri keeps the screen locked and blank: press Ctrl+Alt+F2, log in, and run `penrose-shell noctalia on`.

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
- Look: smooth by default (soft corners, a light edge on raised surfaces, soft shadows). The pixel look swaps them for stepped corners, full bevels, hard offset shadows and block meters. Switch it under "Look" in the quick panel, with `penrose-shell pixel on|off`, or `qs -c penrose ipc call look pixel on`. It is kept in `$cfg/penrose/look.json`; `PENROSE_PIXEL=on|off` in the environment overrides the file. Neither look moves or blinks. Inside the pixel look there is a second switch, off by default: the pixel font Tiny5 (bundled, OFL, with Cyrillic) for text, while paths and commands stay in Plex Mono. Turn it on in the quick panel, with `penrose-shell pixel-font on`, `qs -c penrose ipc call look font on`, or `PENROSE_PIXEL_FONT=on`.

## Layout

| Path | Purpose |
| --- | --- |
| `shell.qml` | Entry point |
| `config/` | Theme (palette, fonts, sizes, smooth or pixel look), strings in ru/en, personal profile |
| `ui/` | Shared pieces every window is built from: `Box` (surface with bevel and shadow), `Panel` (with a title strip), `Button`, `Segmented`, `Meter`, `Stepped` (round or pixel corners) |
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
| `assets/` | Logo, lock screen wallpaper, the Tiny5 pixel font (`fonts/`, OFL) |
| `bin/` | Helper scripts: `penrose-session` (lock, sleep), `penrose-logind-watch` (sleep events for the lock), `penrose-wifi-connect`, `penrose-claude-usage` (Claude limits for the bar widget) |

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

Some features follow ideas from other SIGNALIS desktop projects: the drawn key cheatsheet and the power menu from [kasasagi-os](https://github.com/wgibs0n/kasasagi-os); the OSD, the polkit window and the separate lock process with auto-lock from [signalis-shell](https://github.com/anna-oake/nixos-config/tree/main/packages/signalis-shell) by anna-oake. The look (one shared surface for panels, buttons and fields, bevels, title strips, key caps, the optional pixel look with stepped corners and hard shadows) follows ideas from [angelOS](https://github.com/MixaDoDs/AngelOS-Dotfiles) by MixaDoDs. No code, assets or fonts were copied; everything here is written from scratch. See [CREDITS.md](../../CREDITS.md).

## Screenshots

Everything works through `qs -c penrose ipc call shot <name>`. The screen is captured first (so menus that close on a key press are still in the picture), shown frozen with a dim shade, and you choose what to take.

| Command | What it does |
| --- | --- |
| `shot menu` | the menu: what to take, delay (none, 3, 5, 10 s), look of the selection, what Enter does |
| `shot region` | drag an area, or click a window; then tools and actions appear under it |
| `shot window` / `shot screen` | click a window / the whole screen under the pointer |
| `shot quick` | drag an area, it is copied and saved at once |
| `shot text` | drag over text: it is recognised (Russian + English) and copied |
| `shot qr` | drag over a QR code (a click searches the whole screen): the content is copied, links get an "Open link" button |
| `shot last` | the same area as last time |
| `shot delayed region 5` | any mode after N seconds (a number counts down in the corner) |
| `shot cancel` | stop |

While choosing, the window under the pointer is outlined: click takes only that window, drag selects your own area. A click where there is no window takes the whole screen or the active window, as set in the menu. **Tab** changes the look of the selection (frame, corners, crosshair, crop marks), **M** switches the loupe, **F** takes the whole screen, **Shift** keeps a square, right click goes back one step, Esc closes. With an area chosen you can drag it, pull its edges, nudge it with the arrow keys (Shift = 10 px, Ctrl = resize), and draw: **1** arrow, **2** box, **3** pen, **4** marker, **5** text, **6** numbers, **7** pixelate, **8** black out, `[` `]` thickness, Ctrl+Z / Ctrl+Y undo and redo. **Enter** does what the menu says (copy and save by default), **Ctrl+C** copies, **Ctrl+S** saves, **T** reads the text, **Q** reads a QR code, **P** pins the picture. A pinned picture can be dragged, scaled with the wheel and closed with right click or Esc.

Results (path, recognised text, QR content) show as cards bottom right; short ones go away after 6 s, text and errors stay until closed.

Pictures go to `~/Pictures/Screenshots` (`PENROSE_SHOT_DIR` changes it). `PENROSE_OCR_LANGS=rus+eng` picks the recognition languages. Settings (look, delay, Enter action) are kept in `~/.local/state/signalis-penrose/screenshot.json`.

Needs `grim` and `wl-clipboard`; text recognition needs `tesseract` with the `rus` and `eng` data, QR needs `zbar`:

```bash
sudo pacman -S grim wl-clipboard tesseract tesseract-data-rus tesseract-data-eng zbar
```

Missing programs are reported in the menu and in the result card with this command; the rest keeps working.

**Keys.** `penrose-shell on` adds `Mod+Print` (menu), `Mod+Shift+Print` (area), `Mod+Ctrl+Print` (read text) and `Mod+Alt+Print` (read QR code), but only those that no `.kdl` in your niri folder uses already. `Print`, `Ctrl+Print`, `Alt+Print` and `Mod+Shift+S` keep doing whatever they do now; to use the Penrose tool there, point them at `qs -c penrose ipc call shot region` yourself. The helper `bin/penrose-shot` can be used alone (`penrose-shot ocr picture.png`).
Some features follow ideas from other SIGNALIS desktop projects: the drawn key cheatsheet and the power menu from [kasasagi-os](https://github.com/wgibs0n/kasasagi-os); the OSD, the polkit window and the separate lock process with auto-lock from [signalis-shell](https://github.com/anna-oake/nixos-config/tree/main/packages/signalis-shell) by anna-oake. No code, assets or fonts were copied; everything here is written from scratch. See [CREDITS.md](../../CREDITS.md).

## Window list

![All windows](../../docs/window-list.png)

`qs -c penrose ipc call windows toggle`, **Mod+Alt+Tab** (added by `penrose-shell on` when that key is free) or "Window list" in the logo menu shows every open window, one row per workspace, wider windows as wider cards. Type to search by title or program. Arrows and Tab select, Enter goes to the window, Delete or Ctrl+W closes it, Esc leaves. With the mouse: click goes, the cross or the middle button closes. It opens on the window you used before the current one. niri's own overview (Mod+Tab) is unchanged.

There are no pictures of the windows: niri 26.04 gives other programs no way to capture a single window. (niri's own Alt+Tab switcher does show pictures.) The list exists only while it is open.

## Settings window

Open the window with `qs -c penrose ipc call settings toggle` (the same command works as a key bind, for example `Mod+Comma { spawn "qs" "-c" "penrose" "ipc" "call" "settings" "toggle"; }` in Niri's config.kdl). Menus open it with `Settings.windowOpen = true`.

Every change is written at once to `~/.config/penrose/settings.json` and applied by the running shell and the lock process without a restart; editing the file by hand works the same. Missing keys use their defaults (`services/Settings.qml`), `reset` in "About" empties the file.

The old variables still work and win over the file: `PENROSE_CLIPBOARD=off`, `PENROSE_CLIPBOARD_LIMIT_GB`, `PENROSE_OSD=off`, `PENROSE_POLKIT=off`, `PENROSE_REDUCE_MOTION=1`, `PENROSE_LANG`, `PENROSE_LOCK_AFTER`, `PENROSE_SCREEN_OFF_AFTER` (seconds) and `PENROSE_LOCK_ON_SLEEP=off`. A setting held by one is shown locked in the window with the variable's name.

Pixel look, night mode and the screenshot click action are shown in the window but stay owned by their own parts of the shell (`Theme`, `NightMode`, `Screenshot`); the window only calls them, so there is one source of truth for each. Code reads a setting with `Settings.value("section.name")`.

## First-run window

A new install (`penrose-shell on` with no earlier copy of the shell and no `settings.json`) shows a three-step window once: language, colour profile with a preview, and the main keys read from your niri config. It can be skipped; an update never shows it. Open it again from Settings → About or with `qs -c penrose ipc call welcome open`. Cloud check: `tools/headless/welcome.sh`.

## Claude limits in the bar

The "Claude 5ч 23% нед 41%" cell shows the 5-hour and 7-day usage of your Claude plan. The numbers come only from Claude Code itself: it passes `rate_limits` to its status line command, and `bin/penrose-claude-usage` saves them to `~/.cache/penrose/claude-usage.json`. Run `bin/penrose-claude-usage install` once (it backs up `~/.claude/settings.json` and keeps your old status line working); undo with `uninstall`. The numbers appear for claude.ai Pro/Max plans after the first answer in a session and refresh while Claude Code runs; a window whose reset time has passed is dropped. Turn the cell off in settings (`module.claude`).

If you switch on "Claude limits: ask Anthropic" in settings (off in a new install; it stays on where an older copy already used it), the shell also asks Anthropic every 5 minutes, even without Claude Code running (`penrose-claude-usage fetch`), using the sign-in Claude Code keeps in `~/.claude/.credentials.json`. The token goes only to api.anthropic.com and is never saved. This endpoint is not in Anthropic's public docs and may change; the status line route above stays as the documented fallback. The setting is `claude.fetch`.

## Colour profiles

Wallpapers are chosen in the settings window, "Display and wallpaper": nine built-in pictures in the colours of the profile (`tools/build-wallpaper-styles.py` draws them; all original art) or your own file. Every monitor can have its own picture, and so can the lock screen. "Wallpaper follows the time of day" lays a slow tint over the picture (warm morning, amber evening, dark night; off by default, `PENROSE_HOUR=21 …` previews an hour). Picture changes fade, nothing flashes. Per-monitor pictures and the tint need Penrose to draw the wallpaper (`noctalia off`).

The same page has "Signalis pictures from the internet": a list of official and fan pictures with their authors (`assets/wallpaper-catalog.json`, links only). Nothing is downloaded until you press a button; `bin/penrose-wallpaper-get` then saves the file from its original address into your own pictures (https only, catalog addresses only, pictures up to 25 MB). Where there is no direct link, the button opens the author's page. The pictures are not part of Penrose or its MIT licence.

Five profiles: Penrose (default, unchanged), Medbay (cold teal), Amber (CRT terminal), Poster (light, cream and red) and Frost (light, cold grey-white). Red is the accent in all of them and still means only "current or selected". Switch in the quick panel, the logo menu («Цветовая тема») or the settings window; the bar, the lock screen and the wallpaper change at once, and kitty, btop, GTK and Qt programs follow if `themes/apply.sh install` was run. Colours live in `tools/profiles.py`; `tools/build-themes.py` checks contrast (text 4.5:1 or more, main text 7:1) and writes `config/Profiles.qml`, `themes/<profile>/` and `noctalia/palettes/`; `tools/build-wallpapers.py` recolours the wallpapers. Preview: `docs/profiles-preview.png`.

**Light and dark.** `qs -c penrose ipc call theme toggle` switches between the dark and the light profile you used last (at first Penrose and Poster); `theme set dark`, `theme set light` and `theme get` exist too. The settings window has the same choice under «Вид» → «Тема». On niri the old picture cross-fades into the new one, and at most one dark/light switch a second is accepted, so a held key cannot make the screen flash. A key that ran `noctalia msg theme-mode-toggle` is pointed at this by `penrose-shell noctalia off` and by every later `penrose-shell on`.

**Colours from the wallpaper** (Settings → Appearance, off by default). When your own picture is the wallpaper, Penrose picks the profile that suits it: warm pictures give Amber, teal and blue ones Medbay, bright ones Poster or Frost, the rest Penrose. Only the five contrast-checked profiles are used, so text stays readable. The picture is looked at once, when it changes; switching the option off brings your previous profile back.

## Moving settings to another computer

Settings → Move settings, or `penrose-shell settings export FILE` and `penrose-shell settings import FILE` (`settings undo` puts the old ones back). The file holds the look, bar, widgets, power, screenshot and plugin settings. It never holds passwords or tokens, clipboard history, notes, your pictures or any path on your disk. Loading checks every value, keeps only known keys, runs nothing from the file and backs up your current settings first. Plugins themselves are not installed.
