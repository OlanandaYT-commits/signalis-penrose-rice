# SIGNALIS Penrose

**English** · [Русский](README.ru.md)

Looking for the orange-and-cyan setup? See the [SIGNALIS port for Hyprland](https://github.com/OlanandaYT-commits/i3-signalis/tree/hyprland/port).

An unofficial SIGNALIS-inspired desktop for [Niri](https://github.com/YaLTeR/niri). Penrose pairs a dark green palette with red focus accents, four named workspaces, and **its own shell written for [Quickshell](https://quickshell.org)**: bar, launcher, lock screen, notifications, clipboard history, screenshots and a settings window. The name comes from the Penrose-512, the small two-person scout ship of the game, and the shell plays its onboard terminal ([how the lore is used](docs/lore.md)).

![A tour of Penrose: desktop, lock screen, launcher, key cheatsheet, screenshot menu](docs/penrose-tour-en.gif)

<sub>The tour fades slowly between real captures and never flashes.</sub>

## What you get

- **Bar** on every screen: system menu behind the logo, workspaces, tray, music, keyboard layout, sound, Wi-Fi, CPU, memory, battery, a calendar behind the clock, and a Claude usage-limits cell.
- **Launcher** with search, pinned apps (Alt+1…6) and recent folders, plus a calculator, emoji search and switching to open windows.
- **Lock screen** drawn as an access card, with PAM password check, Caps Lock warning, auto-lock and lock before sleep. It runs as its own process, so a bar crash cannot unlock anything.
- **Screenshots** like ShareX: area, window or screen, a loupe, a timer, marks (arrow, box, pen, marker, text, numbers, pixelate), pin on screen, plus text recognition (Russian and English) and QR reading.
- **Clipboard history** (cliphist) with search, filters, pinned texts and pictures.
- **Notifications**, sound and brightness level, low-battery warning, administrator password window.
- **Key cheatsheet** (`Mod+F1`): a drawn keyboard filled from your own Niri binds.
- **Settings window**: look, bar parts, clipboard, power and lock, saved live.
- **Colour profiles** and an optional pixel look; a smooth look is the default. Nothing blinks or flashes, and `PENROSE_REDUCE_MOTION=1` turns animations off.
- **Colours for other programs**: kitty, btop, GTK, Qt and KDE apps, VSCodium.

Your own Niri shortcuts always stay in charge: Penrose only adds keys that are free, and every file the installer touches is backed up first.

## Screenshots

Real captures from a nested Niri session (no flashing, animations off). The account name, Wi-Fi name and computer name are replaced with neutral ones; the clipboard and terminal text is made up.

| | |
| --- | --- |
| ![Desktop and bar](docs/screenshots/real/en/desktop.png)<br>Desktop and bar | ![Lock screen: access card](docs/screenshots/real/en/lock.png)<br>Lock screen: access card |
| ![Launcher](docs/screenshots/real/en/launcher.png)<br>Launcher | ![Key cheatsheet from your Niri binds](docs/screenshots/real/en/keys.png)<br>Key cheatsheet from your Niri binds |
| ![Screenshot menu](docs/screenshots/real/en/shotmenu.png)<br>Screenshot menu | ![Quick settings and colour profiles](docs/screenshots/real/en/quick.png)<br>Quick settings and colour profiles |
| ![Clipboard history](docs/screenshots/real/en/clipboard.png)<br>Clipboard history | ![Settings window](docs/screenshots/real/en/settings.png)<br>Settings window |
| ![Notifications](docs/screenshots/real/en/notifications.png)<br>Notifications | ![System menu behind the logo](docs/screenshots/real/en/system.png)<br>System menu behind the logo |

Optional, switched on by you with one command: a login screen (greetd) and a boot splash (Plymouth) in the same look, with rollback. See [docs/login.md](docs/login.md).


## Requirements

The original setup ran on CachyOS with Niri 26.04 and Noctalia 5.5. The public profiles were checked with Niri 26.04 and Noctalia 5.6.0. Install IBM Plex Sans and IBM Plex Mono for the preview typography. Kitty, Brave, Dolphin, and VSCodium are optional. Edit the associated shortcuts and launcher pins if you use other applications.

## Installation

Run the installer from the repository root:

```bash
./install.sh                 # asks for English or Russian
./install.sh --lang ru --vscodium
./install.sh --dry-run       # show what would change
```

The installer checks for Niri, Noctalia and the IBM Plex fonts, and keeps your own shortcuts: a Penrose key that `config.kdl` already uses is left out (`--penrose-keys` lets Penrose take them over instead). It backs up every file it touches to `~/.local/state/signalis-penrose/`, copies the profile, and adds `include "penrose.kdl"` at the end of `config.kdl` (includes are positional, so Penrose layout and window rules only win when the include comes last). Then it runs `niri validate` and `noctalia config validate`. If either fails, it puts the backup back. To switch languages, run it again with the other `--lang`.

If Quickshell (`qs`) is installed, the installer also offers the Penrose bar (beta) in place of the Noctalia bar; see [quickshell/penrose](quickshell/penrose/README.md). `--shell` turns it on without asking, `--no-shell` skips it. Noctalia keeps the lock screen and the launcher until you run `penrose-shell noctalia off`, which hands those to Penrose too (`penrose-shell noctalia on` brings Noctalia back).

Settings saved through Noctalia's UI can override the TOML files. If needed, select Penrose and your language in Settings. Log out and back in if the interface language stays cached.

### Shortcuts

`Mod+Shift+/` shows all of them. The main ones:

| Keys | Action |
| --- | --- |
| `Mod+Space`, `Mod+Tab`, `Mod+V` | Launcher, overview, clipboard |
| `Mod+1–4`, `Mod+Ctrl+1–4` | Go to a workspace, move the column there |
| `Mod+H/J/K/L` | Focus left, down, up, right |
| `Mod+Shift+H/L`, `Mod+Shift+J/K` | Move the column left or right, move the window down or up |
| Volume, mute, mic, media and brightness keys | Change them through Noctalia, with its on-screen indicator |
| `Print`, `Ctrl+Print`, `Alt+Print` | Screenshot of a region, the screen, the focused window |
| `Mod+Shift+S` | Freeze the screen and annotate a screenshot |
| `Mod+Alt+L` | Lock screen |

The bar hides empty workspaces. Niri always keeps one extra unnamed workspace at the end, and this keeps it from showing up as "5". Set `hide_when_empty = false` in `noctalia/penrose.toml` to always show all four names.

### Manual installation

1. Back up your Niri and Noctalia configuration directories and the Noctalia state directory (`${XDG_STATE_HOME:-$HOME/.local/state}/noctalia`).
2. Copy the configuration files:

   ```bash
   lang=en
   cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
   install -Dm644 noctalia/palettes/Penrose.json "$cfg/noctalia/palettes/Penrose.json"
   install -Dm644 noctalia/penrose.toml "$cfg/noctalia/90-penrose.toml"
   install -Dm644 "noctalia/$lang.toml" "$cfg/noctalia/91-penrose-language.toml"
   install -Dm644 "niri/$lang.kdl" "$cfg/niri/penrose.kdl"
   ```
3. Add `include "penrose.kdl"` once at the end of `$cfg/niri/config.kdl`.
4. Run `niri validate -c "$cfg/niri/config.kdl"` and `noctalia config validate`, then `noctalia msg config-reload`.

### Editing the Niri profile

`niri/en.kdl` and `niri/ru.kdl` are generated. Edit `niri/penrose.kdl.in` for keys and layout, and `niri/lang/<lang>.txt` for workspace names and shortcut titles, then run `tools/build-niri.sh`. A new language only needs a new strings file (and a matching `noctalia/<lang>.toml`).

### Optional VSCodium theme

`./install.sh --vscodium` installs it. To do it by hand, copy `vscodium/` into `~/.vscode-oss/extensions/local.signalis-penrose-1.0.0/`. Restart VSCodium and choose **SIGNALIS — Penrose** in **Preferences: Color Theme**.

### Rollback

Run `./install.sh --uninstall`. It turns the Penrose bar off and removes it if it was on, removes the include and the Penrose files and puts back the files the first install replaced. If you changed Noctalia settings in the UI, restore the backed-up Noctalia state with Noctalia stopped.

## Updating

```sh
penrose-update            # download the newest version and switch to it
penrose-update --check    # only say whether there is a newer one
penrose-update --rollback # go back to the version before the last update
```

No clone is needed. If the new version does not start, the old one is put back
automatically; your settings are never touched. While the screen is locked the
command changes nothing. If `penrose-update` is not installed yet, run
`quickshell/penrose/bin/penrose-update` from your clone once.

## App colours

The same palette for programs other than the bar: kitty, btop, GTK 3/4 apps, Qt apps (qt6ct) and KDE apps such as Dolphin. `./install.sh --apps` (or `themes/apply.sh install`) adds them; `--uninstall` puts your own config files back exactly as they were. Every file it touches is copied to `~/.local/state/signalis-penrose/apps/` first, and your own settings stay: it only adds an include or an import line, or changes the colour setting. The files in `themes/` are generated from the palette by `tools/build-themes.py`. For Qt, set `QT_QPA_PLATFORMTHEME=qt6ct` in your session; for GTK 4 apps with libadwaita the colours apply after a restart.

## Ideas and bugs

[Suggest an idea](https://github.com/OlanandaYT-commits/signalis-penrose-rice/issues/new?template=3-idea-en.yml) or [report a bug](https://github.com/OlanandaYT-commits/signalis-penrose-rice/issues/new?template=4-bug-en.yml). Code, plugins and wallpapers: see [CONTRIBUTING](CONTRIBUTING.md#english). Security problems go privately, as [SECURITY.md](SECURITY.md) says.

## AI assistance and license

This rice was created primarily with AI assistance. An estimated 3% was written by hand.

The published code and configuration are available under the [MIT License](LICENSE). See [credits](CREDITS.md) for attribution. The look of the Penrose shell (shared surfaces with bevels, title strips, the optional pixel look) borrows ideas from [angelOS](https://github.com/MixaDoDs/AngelOS-Dotfiles) by MixaDoDs; no code or pictures were copied.

The MIT License lets anyone use, change and share this project. We also ask, as a request and not a license term, that nobody uses it for malware, breaking into systems without permission, fraud, spying on people or other harm.
