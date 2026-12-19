# Login screen and boot splash

The same look as the lock screen: the access pass, the clock, the wallpaper of your colour profile. Nothing blinks, fades or flashes (photosensitive safety). Language, profile and card follow your Penrose settings (Russian by default on a Russian system).

![Login screen, drawn in the cloud test in mock mode](login-greeter-preview.png)

**Nothing is switched on by the main installer.** A mistake in a login manager can leave you without a login, so you turn these on yourself, one command each. `--dry-run` shows what would happen without changing anything.

```bash
tools/penrose-login status              # what is installed, what is missing
tools/penrose-login try                 # see the login screen in a window (password: penrose)
sudo tools/penrose-login greeter install    # login screen, from the next boot
sudo tools/penrose-login boot install       # boot splash
sudo penrose-login uninstall                # roll everything back
```

## Step by step for a first try

1. Look first, change nothing: `tools/penrose-login try` opens the login screen in a window (password `penrose`). Close the window to stop.
2. Open a text console you can fall back to: press Ctrl+Alt+F3 once to check you can log in there, then Ctrl+Alt+F2 or F1 to come back to the desktop.
3. Install the login screen: `sudo tools/penrose-login greeter install`. Nothing changes until you reboot.
4. Reboot and log in. If the Penrose screen does not appear, you get a plain text login; sign in there.
5. Want the old one back? `sudo penrose-login uninstall`, then reboot.
6. The boot splash is separate: `sudo tools/penrose-login boot install`, and the same `uninstall` removes it.

## Login screen (greetd + Quickshell)

- Needs `greetd`, `niri`, a Quickshell built with the greetd module (`-DSERVICE_GREETD=ON`), IBM Plex fonts installed system-wide.
- It runs in greetd as user `greeter` inside a bare niri with no shortcuts (`/etc/penrose-greeter/niri.kdl`, keyboard layouts copied from your niri config). After a good password it starts `niri-session`.
- Several accounts: chips under the field, arrow keys while the field is empty. The last account is remembered.
- Safe fallback: if the greeter or niri fails to start, greetd's plain text login (`agreety`) opens instead.
- Install takes effect on the **next boot**; your session is not touched. The previous `/etc/greetd/config.toml` and the previous login manager are saved in `/var/lib/penrose-login`.
- Rollback without this repo, from a text console (Ctrl+Alt+F3): `sudo penrose-login uninstall` (installed to `/usr/local/sbin`). If nothing else works, boot with `systemd.unit=multi-user.target`, log in, run the same command.
- Only language, colour profile and card choice are copied to the login screen. Your picture and other settings stay in your home.

## Boot splash (Plymouth)

- Theme in `plymouth/penrose/`: the tribar, the name and a still progress bar that only grows. A disk-password (LUKS) prompt in Russian and English. PNGs are built by `tools/build-plymouth.py`.
- `boot install` asks for `yes` first (or `--yes`). Before it rebuilds the boot image it copies the current images to `/var/lib/penrose-login/boot-images`. `uninstall` puts the old theme back and rebuilds the image again.
- Check first, change nothing: `tools/penrose-login boot install --dry-run`. Keep a text console (Ctrl+Alt+F3) or a live USB in reach on the first reboot; if the splash misbehaves, press Esc or boot once with `plymouth.enable=0` in the kernel line.
- It must be in the boot image. The tool checks this and only rebuilds the image when it is ready: Plymouth installed, `splash` in the kernel options, the `plymouth` hook in `/etc/mkinitcpio.conf` (Arch). If something is missing it installs the theme, tells you exactly what to add, and does not rebuild.

![Boot splash layout (drawn from the theme PNGs, not a real Plymouth run)](login-plymouth-layout.png)

## What is tested where

Tested in the cloud (`tools/headless-test.sh run`, shot `greeter.png`): the greeter screen loads without QML errors in mock mode. Install and rollback were run against stub commands.
**Not tested without real hardware:** the real greetd conversation and PAM, niri as the greeter compositor, the fallback to `agreety`, multi-monitor, the Plymouth script itself (only the layout was drawn from the same PNGs), booting with the new image. Try `penrose-login try` first, then install, and keep a text console in reach on the first reboot.
