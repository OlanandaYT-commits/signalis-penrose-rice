# Security

Penrose is a desktop theme and a shell that runs as your user. It has no
server, no network service of its own and no telemetry.

## Reporting a problem

Please use GitHub's private reporting (Security tab → Report a vulnerability)
and not a public issue, so a fix can come before the details.

## What the project does about it

- **Text from other people is plain text.** Wi-Fi and Bluetooth names, notifications, track titles, QR codes and polkit messages are shown as plain text, never as rich text (rich text can load pictures from the web). `tests/check-qml.py` fails if a `Text` does not say so.
- **Nothing is fetched because a notification asks.** Notification pictures are read from local files only. Cover art comes from a file or over https.
- **Passwords stay out of the process list.** The Wi-Fi password goes to `nmcli` through a private temporary file (mode 0600 in `$XDG_RUNTIME_DIR`), and clipboard entries are only ever named by number on a command line.
- **The computer never sleeps unlocked.** The session menu locks first and does not sleep when no lock screen answers; the lock also runs before lid close.
- **Installer changes are reversible.** Every file is copied before it is changed, your own settings stay, and `--uninstall` puts them back.
- **No unlock from outside.** The only way off the lock screen is a PAM password check; the IPC command can lock, never unlock.

## Known limits

- The clipboard history (`cliphist`) keeps what was copied in `~/.cache/cliphist/` (mode 0600) until it is wiped. `cliphist` skips entries a password manager marks as sensitive, but a password copied from another place is kept. Use "Clear all" in the clipboard window, or turn the history off with `PENROSE_CLIPBOARD=off`.
- Any program running as you can use the shell's IPC (`qs ipc`), for example to lock the screen or open a window. That is the same trust level as running as you.
- Notification senders can name themselves anything, so a program can look like another one.
