# Troubleshooting

Start with the health check. It is read-only:

```bash
~/myxfce/doctor.sh          # full report
~/myxfce/doctor.sh --quiet  # only warnings and failures
```

The latest installer report is in `~/.local/state/xfce-workstation/reports/`.

## Installer problems

**"Run as your normal user"**
The installer refuses to run as root. Run it as your regular user. `sudo` is requested only for `pacman`.

**"Not an X11 session" or XFCE not detected**
This project targets XFCE 4.20 on X11. Under Wayland, log in with the *Xorg* session. `doctor.sh` reports the session type.

**"xfconfd is not reachable; … was not applied"**
Run the installer inside the XFCE session, or re-run `./scripts/configure-xfce.sh` from a terminal in it. The configuration files are still deployed. Only the live xfconf values are skipped.

**pacman reports a conflict or a stale database**
The installer never runs `pacman -Sy` or `-Syu`. If a package fails because the database is out of date, run `sudo pacman -Syu` yourself after reading the Arch news, then re-run `./install.sh --no-packages` for the configuration step. Do not force packages with `--overwrite`.

**An AUR package failed to build**
AUR packages are optional and are never installed without your confirmation. Skip them and continue. You can install them later with your own AUR helper after reviewing the PKGBUILD.

**Theme or font download failed (TLS or network error)**
Downloads are pinned to a specific version and SHA-256. A failed download is reported as a warning, and the affected theme or font is skipped. The rest of the install continues. Re-run `./scripts/install-assets.sh` once the network is available. A checksum mismatch is a hard error. Do not bypass it: it means the file differs from the pinned version.

## Desktop problems

**The panel or theme looks unchanged after install**
Log out and log back in, or run `xfce4-panel -r` and `xfwm4 --replace &`. The GTK theme is read at application start, so already-open apps may need a restart.

**Screen tearing or stutter with NVIDIA**
The window manager uses `vblank_mode` from `config/xfce4/xfconf/xfwm4.tsv`. Try, in order:
1. `xfconf-query -c xfwm4 -p /general/vblank_mode -s glx`
2. `xfconf-query -c xfwm4 -p /general/vblank_mode -s xpresent`
3. `xfconf-query -c xfwm4 -p /general/vblank_mode -s off`

Your NVIDIA driver settings are never changed by this project. Check `nvidia-smi` and your `xorg.conf.d` (if you have one) to confirm the driver is the proprietary one.

**Fonts look wrong or Persian text falls back**
Run `fc-list | grep -i vazirmatn`. If it is missing, the font download was skipped (see above). Persian text then uses Noto Sans Arabic from the `noto-fonts` package, which is supported but less refined.

**Cursor or icon theme not applied**
Phinger cursors are installed to `~/.local/share/icons`. Check that `/Gtk/CursorThemeName` is `phinger-cursors-dark` (`xfconf-query -c xsettings -p /Gtk/CursorThemeName`). Some applications need a restart to pick up a new cursor.

**The keyboard shortcut does nothing**
Check the binding with `xfconf-query -c xfce4-keyboard-shortcuts -l -v | grep -i <key>`. If two shortcuts share a key, the later one wins. Duplicates are caught by `tests/run-tests.sh`.

**Lid close or suspend behaves unexpectedly**
xfce4-power-manager and systemd-logind both handle the lid. This project sets the XFCE side only and does not change `/etc/systemd/logind.conf`. Check `xfconf-query -c xfce4-power-manager -l -v` for `logind-handle-lid-switch`.

**The screen does not lock**
Locking uses `xflock4` (xfce4-screensaver). If you prefer xscreensaver, install it yourself. This project does not require it and does not configure it.

## Proxy

**I want to check whether the proxy is on**
```bash
xfce-proxy status
```
It is OFF after install, reboot, and login. It is switched on only when you run `xfce-proxy on` (or the shortcut or menu entry). The panel indicator shows the current state.

**Apps ignore the proxy after `xfce-proxy on`**
Only programs started *after* the switch read the proxy variables. Restart the app, or start it from a terminal opened after the switch. Apps that do not honour `HTTP_PROXY`/`SOCKS5` need their own proxy settings.

## zsh, kitty, starship

**zsh is not the login shell**
Run `chsh -s "$(command -v zsh)"` yourself. The installer does not change your login shell. If `chsh` refuses the shell, check that `/usr/bin/zsh` is listed in `/etc/shells`.

**An old `~/.config/fish` directory is still there**
The installer no longer uses fish and does not delete it. Remove it yourself once you are sure you do not need it.

**Starship prompt shows symbols as boxes**
The terminal font must be JetBrains Mono Nerd Font. Check that kitty uses it: `kitty +list-fonts | grep -i jetbrains`.

## Restoring

If something is wrong and you want the previous state back, see [rollback.md](rollback.md).

## Manual test checklist (target machine)

These items cannot be verified in an automated environment. Work through them after the first install on the real machine, and record any failure in the report.

- [ ] `./install.sh --dry-run` prints the expected plan and creates no files
- [ ] `./install.sh` completes, with `doctor.sh` reporting no FAIL
- [ ] Log out and in: the Nordic theme, Papirus icons, and Phinger cursor are applied
- [ ] Panel layout matches `docs/customization.md` (Whisker left, tasklist centre, tray and indicators right)
- [ ] Workspaces: Super+1..4 switches; Super+Shift+1..4 moves the window; four named workspaces appear
- [ ] Shortcuts: Super+Return (kitty), Super+E (Thunar), Super+Space (Whisker), Super+L (lock), Print (screenshot), Super+Alt+P (proxy toggle)
- [ ] Lock screen works with Super+L and with the lid or suspend setting
- [ ] Brightness and volume keys work (brightnessctl, pactl)
- [ ] NVIDIA: no tearing in a video or a window drag; `nvidia-smi` still shows the same driver as before
- [ ] Persian text renders with Vazirmatn in a terminal and in a GTK app
- [ ] zsh starts without errors; autosuggestions and syntax highlighting work; starship prompt appears; `extract`, `mkcd`, `proxy` work
- [ ] `xfce-proxy status` reports OFF after reboot
- [ ] `./uninstall.sh` (or `./scripts/restore-backup.sh --dry-run`) lists only project-created files, then `--baseline` restores the prior state
