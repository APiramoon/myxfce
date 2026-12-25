# myxfce

A reproducible, reversible setup for a polished **XFCE 4.20 desktop on X11** (Arch / CachyOS), with **NVIDIA proprietary drivers**.

It is a set of idempotent shell scripts plus configuration files. It configures *your user account* and installs a curated package list. It does not touch the system beyond `pacman`, and it never changes your drivers, bootloader, kernel, or `pacman.conf`.

> **Status:** the installer, backup/restore, and configuration logic are tested in CI-like checks (see [Testing](#testing)). Live XFCE rendering, NVIDIA behaviour, and the zsh/kitty/starship interactive experience must be verified on the target machine. The checklist is in [docs/troubleshooting.md](docs/troubleshooting.md#manual-test-checklist-target-machine).

## What you get

| Area | Choice |
|---|---|
| Desktop | XFCE 4.20, X11 session, xfwm4 compositor tuned for NVIDIA (`vblank_mode`, no tearing-prone defaults) |
| Look | Nordic GTK/xfwm4 theme (GPL-3.0), Papirus-Dark icons, Phinger cursors, graphite and cyan palette |
| Fonts | Inter (UI), JetBrains Mono Nerd Font (terminal and code), Vazirmatn (Persian), Noto (fallback, Arabic) |
| Panel | One top panel: Whisker menu, pager, tasklist, system tray, power, proxy indicator, clock |
| Terminal | kitty with a matching palette |
| Shell | zsh with starship prompt, autosuggestions and syntax highlighting, aliases, `extract`, `mkcd`, and a `proxy` helper |
| Power | Lid, battery and DPMS settings that do not fight systemd-logind |
| Launcher | Whisker menu only. Rofi and similar tools are not installed |
| Proxy | Phone-tethering proxy toggle, **always OFF at install and boot** |

Everything is in plain text under `config/`, `packages/`, and `scripts/`. Read them before running anything.

## Requirements

- Arch Linux or CachyOS, **X11** session with XFCE 4.20 installed
- NVIDIA proprietary driver already installed and working (this project never installs or replaces it)
- A regular user account with `sudo` (the installer refuses to run as root)
- `git`, and network access for `pacman` (and the AUR helper, if you use optional AUR packages)

## Install

```bash
git clone https://github.com/APiramoon/myxfce.git ~/myxfce
cd ~/myxfce

./install.sh --dry-run        # 1. see exactly what would happen. Changes nothing.
./install.sh                  # 2. default profile: essential + recommended packages
```

Profiles and options:

| Flag | Effect |
|---|---|
| `--minimal` | essential packages only |
| `--default` | essential + recommended (default) |
| `--full` | also asks, one by one, about optional packages (never automatic) |
| `--dry-run` | prints every action, writes nothing |
| `--no-packages` | only applies user configuration; skips `pacman` and the AUR |
| `--with-flathub` | adds the Flathub remote, user-level only, with Flatpak overrides |
| `--restore` | returns managed files to the pre-install state (see [docs/rollback.md](docs/rollback.md)) |

Run the installer from inside your XFCE session (or a terminal within it). Some steps, such as applying xfconf settings, need the running session. If the session is not reachable, the step is skipped with a warning and the report says so. Log out and back in once after the first install.

## What the installer does, in order

1. **Preflight**: checks the OS, XFCE version, X11 session, GPU and NVIDIA driver, AUR helper, disk space, and network. Read-only.
2. **Snapshot**: copies every path it may change into `~/.local/state/xfce-workstation/backups/` before touching anything. The first snapshot is the permanent `baseline`.
3. **Packages** (`scripts/install-packages.sh`): installs only what is missing (`pacman -S --needed`). It never runs `pacman -Sy` or `-Syu`, never edits `pacman.conf`, and never disables signature checks.
4. **Assets** (`scripts/install-assets.sh`): downloads the theme and font sources **pinned to a version and SHA-256**, verifies them, then installs them under `~/.local/share`.
5. **Configuration**: XFCE, GTK, fonts, panel, keyboard shortcuts, terminal, zsh, power, and the proxy toggle. Each script backs up before it writes, and re-running it changes nothing that is already correct.
6. **Health check** (`doctor.sh --quiet`) and a report in `~/.local/state/xfce-workstation/reports/`.

## Safety guarantees

- **No destructive cleanup.** Restores only remove files this project created, and `uninstall.sh` asks you to confirm first. Personal files (`~/Documents`, `~/Pictures`, your own wallpapers, your own fonts) are never in scope.
- **No overwrite without backup.** Existing configuration is snapshotted first. Your own wallpaper is kept when it is already set.
- **System and user separation.** Only `pacman` runs as root (through `sudo`). Everything else is user-level.
- **No NVIDIA, bootloader, or kernel changes.** The GPU driver is detected and reported, never modified.
- **No `pacman -Syu`.** Upgrade your system yourself after reading the Arch news: `sudo pacman -Syu`.
- **No `curl | bash`.** Downloads are pinned and checksum-verified.
- **AUR packages are opt-in** and always visible in `packages/optional.txt` (marked `aur:`). Review them before installing.
- **Proxy is never auto-enabled.** See [Phone proxy](#phone-proxy).
- **xscreensaver is not required.** Locking uses `xflock4` (xfce4-screensaver). Nothing depends on xscreensaver.

## Updating

```bash
cd ~/myxfce && ./update.sh
```

`update.sh` runs `git pull --ff-only` (skipped if you have local changes) and then re-runs the installer. It never upgrades system packages.

## Uninstall and rollback

```bash
./uninstall.sh                          # restores the baseline snapshot after confirmation
./scripts/restore-backup.sh --list      # list every snapshot
./scripts/restore-backup.sh --latest    # undo only the last change
```

Packages are never removed. Restores are logged and are themselves reversible, because every restore first writes a `pre-restore` snapshot. See [docs/rollback.md](docs/rollback.md).

## Phone proxy

A user-level toggle for tethering through a phone:

```bash
xfce-proxy status     # shows ON or OFF
xfce-proxy on         # sets HTTP and SOCKS5 proxy variables for new sessions
xfce-proxy off
xfce-proxy toggle     # bound to Super+Alt+P; also available from the panel indicator
```

It is OFF after install and after every reboot or login, until you switch it on. Its state lives in `$XDG_RUNTIME_DIR`, which is cleared at logout, so it can never come back on by itself. It does not touch NetworkManager. The zsh `proxy` function calls the same toggle and applies the change to the current shell. See [docs/customization.md](docs/customization.md#changing-the-proxy-endpoints) to change the endpoints.

## Repository layout

```
install.sh  uninstall.sh  update.sh  doctor.sh     entry points
lib/                  shared helpers: logging, deploy, backup, xfconf, detection
scripts/              one script per area (packages, assets, each configure-*.sh, restore)
packages/             essential.txt, recommended.txt, optional.txt (the package lists)
config/               every configuration file deployed to your home directory
assets/               wallpaper and screenshot notes (no binary assets are bundled)
docs/                 troubleshooting, rollback, customization, packages, third-party notices
tests/run-tests.sh    static and behavioural checks (runs without XFCE)
```

## Testing

```bash
./tests/run-tests.sh
```

This runs without an Arch or XFCE system. It checks shell syntax and shellcheck, executable bits, xfconf table structure, TOML, XML, and desktop entries; the package lists; that no code path runs `pacman -Sy`/`-Syu`, edits `pacman.conf`, or pipes a download into a shell; that the dry run changes nothing; that re-runs are idempotent; that the proxy is OFF by default; that restore brings back exactly the pre-install state while personal files are untouched; and regressions for snapshot collisions and TSV parsing.

**Not testable here, and must be checked on the target machine:** XFCE runtime behaviour, applied xfconf settings, NVIDIA compositing, theme rendering, zsh/kitty/starship, and the package installation itself. The manual checklist is in [docs/troubleshooting.md](docs/troubleshooting.md#manual-test-checklist-target-machine).

## Documentation

- [docs/troubleshooting.md](docs/troubleshooting.md): common problems, `doctor.sh`, and the target-machine test checklist
- [docs/rollback.md](docs/rollback.md): snapshots, `--restore`, `uninstall.sh`
- [docs/customization.md](docs/customization.md): changing palette, panel, shortcuts, fonts, proxy endpoints
- [docs/packages.md](docs/packages.md): what each package list contains and why
- [docs/third-party.md](docs/third-party.md): the themes, fonts, and icons used, their licences, and attribution

## Licence

Scripts and configuration are MIT-licensed (see [LICENSE](LICENSE)). Third-party themes, fonts, and icons keep their own licences. See [docs/third-party.md](docs/third-party.md).
