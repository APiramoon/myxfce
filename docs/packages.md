# Packages

Packages come from three lists in `packages/`. The installer reads them with `scripts/install-packages.sh`.

| List | Installed by | Purpose |
|---|---|---|
| `essential.txt` | every profile (`--minimal`, `--default`, `--full`) | the XFCE 4.20 desktop, NVIDIA-compatible X11 pieces, fonts, the terminal and shell |
| `recommended.txt` | `--default` and `--full` | the everyday applications and tools (file archive, screenshots, clipboard, media, and so on) |
| `optional.txt` | **never automatically**. With `--full`, you are asked one by one (`y/N`). | developer applications, printing, networking tools, and an API client |

## Rules

- The installer runs `pacman -S --needed`. It installs only what is missing. It never runs `pacman -Sy` or `-Syu`, and never removes a package.
- Lines starting with `#` are comments. Blank lines are ignored.
- Entries prefixed `aur:` come from the AUR. They are built by their maintainers. Review the PKGBUILD first. They are never installed in a profile, only from `optional.txt` and only when you agree.
- The NVIDIA driver is **not** in any list. It is already part of your system and is never installed, replaced, or changed.
- Nothing competing with the chosen components is listed. The project uses Whisker (not Rofi), Starship (not Tide or Pure), and xfce4-screensaver through `xflock4` (not xscreensaver).

## Package notes

- **Shell**: `zsh` (MIT), with `zsh-autosuggestions` (MIT) and `zsh-syntax-highlighting` (BSD-3-Clause), all from the Arch `extra` repository. Starship is the prompt.
- **Fonts**: `ttf-jetbrains-mono-nerd` (terminal and code), `inter-font` (UI), `noto-fonts` (fallback and Arabic), `ttf-nerd-fonts-symbols-mono` (icons), and `vazirmatn-fonts` (Persian, AUR). Vazirmatn is also downloaded by `install-assets.sh` when the AUR package is absent.
- **Themes and icons**: `papirus-icon-theme` (GPL-3.0). Nordic and Phinger are downloaded by `install-assets.sh`, not from a package. See [third-party.md](third-party.md).
- **Desktop**: `xfce4-*` packages, including `xfce4-goodies` members the panel uses (Whisker, clipman, genmon, pulseaudio, power manager, cpugraph, and so on).
- **Portals**: `xdg-desktop-portal`, `xdg-desktop-portal-gtk`, and `xdg-desktop-portal-xapp`. `xfce-portals.conf` tells apps which backend to use.
- **Power**: `brightnessctl` (MIT) provides the brightness keys. Its udev rule ships with the package.
- **Archive manager**: `file-roller`. `xarchiver` is no longer in the Arch `extra` repository.
- **Lock**: `xfce4-screensaver` (LGPL-2.1-only), used by `xflock4`.
- **Task manager**: `xfce4-taskmanager` (GPL-2.0-or-later).

## Checking what is installed

```bash
./doctor.sh --quiet   # warns about every essential package that is not installed
```

## Upgrades

Upgrade the system yourself, after reading the Arch news:

```bash
sudo pacman -Syu
```

Then run `./update.sh` to pull and re-apply this repository's configuration. If an upgrade changes a file this project manages, the next run keeps your settings and backs up the old version.
