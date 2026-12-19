# Виджеты рабочего стола / Desktop widgets

Penrose can show small cards on the desktop. They lie **under** all windows (background layer), take no screen space, and only the cards themselves catch the mouse; everywhere else clicks go through. Nothing in them blinks or flashes.

![widgets](widgets-desktop.png)

Settings → **Виджеты / Widgets** turns each one on or off.

| Widget | Shows | Default |
|---|---|---|
| Часы и дата / Clock and date | time, weekday, date | on |
| Нагрузка / System load | processor and memory, last 3 minutes | on |
| Заметка / Note | a text note in `~/.local/share/penrose/notes.txt` (click inside to type, Esc leaves) | off |
| Плеер / Player | track, artist, previous / play / next (any MPRIS player) | off |
| Лимиты Claude / Claude limits | 5-hour and 7-day usage, as in the bar | off |
| plugins | any plugin with `"type": "desktop"` from the [market](plugins.md) | off until installed |

**Move:** hold the top strip of a card and drag; the place snaps to an 8 px grid and is remembered in `~/.config/penrose/widgets.json`. "Lock the widgets in place" stops dragging; "Reset places" lines everything up along the right edge again. Widgets never go under the bar.

**Make your own:** a desktop plugin ([plugins.md](plugins.md)) gets the same card, strip and dragging for free; it only supplies the content and its size (`implicitWidth` / `implicitHeight`). The `anchor` field of `plugin.json` is no longer used for placing (kept for old plugins).

Test without a screen: `tools/headless-test.sh run` turns every widget on (own temporary config) and takes `bar.png`.
`tools/headless-test.sh widgets` drags a card with a virtual mouse and checks that a press on the empty desktop does nothing. Not checked in the cloud (needs niri on a real screen): that clicks really fall through to windows behind, and that the note takes keyboard focus.

**Turn it all off:** Settings → Widgets → "Show widgets", or `PENROSE_WIDGETS=off` in the environment of `qs -c penrose`, or `"desktop.enabled": false` in `~/.config/penrose/settings.json`. The layer window is then not created at all (use this if clicks on the empty desktop misbehave on your compositor).
