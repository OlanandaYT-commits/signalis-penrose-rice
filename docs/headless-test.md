# Testing Penrose without a screen (cloud or CI)

Yes, the real shell runs without a monitor, GPU or niri. `tools/headless-test.sh` does it:

- **Compositor:** sway 1.9 with the headless backend and pixman renderer (it speaks `wlr-layer-shell`, which Quickshell needs). niri itself is not used.
- **Quickshell 0.3** (with the greetd module for the login screen) built from source against **Qt 6.9** from conda-forge (Ubuntu 24.04 only ships Qt 6.4, too old). Build takes about 3 minutes on 4 cores.
- **Desktop widgets:** the run enables all of them (temporary config/data dir) and `bar.png` shows them; see `docs/widgets.md`.
- **Rendering:** `QT_QUICK_BACKEND=software`, screenshots with `grim`.

```bash
sudo tools/headless-test.sh setup   # once
tools/headless-test.sh run          # bar, launcher, power menu, cheatsheet, settings -> headless-shots/
tools/headless-test.sh search       # launcher: calculator, emoji, open windows (fake niri) -> headless-shots/search/
tools/headless-test.sh windows      # list of all windows: keys, search, closing, mouse, memory -> headless-shots/windows/
tools/memory-test.sh                 # RAM (PSS) of the shell and the lock, with limits
tools/headless-test.sh multi        # 3 screens of different size/scale, hot-plug, lock on all -> headless-shots/multi/
```

The run fails if the log has QML errors (bad types, missing modules).

## What does not work there
- No niri: workspaces are empty, niri IPC (`niri msg`) fails, niri-specific binds are not checked.
- No D-Bus session / PipeWire / UPower / MPRIS / tray: those parts show empty or log warnings (ignored).
- The lock screen (`lock.qml`) needs `ext-session-lock`; sway supports it, but PAM unlock is not tested.
- Software rendering: looks right but is not a test of speed or GPU effects.

These still need a real check on the laptop (nested niri, never the working session).
