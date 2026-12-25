# Third-party components and licences

This project's own scripts and configuration are MIT-licensed (see [LICENSE](../LICENSE)). The components below are **not** part of this repository. They are installed from their upstream sources, and each keeps its own licence.

Nothing binary is committed to this repository. The download scripts fetch pinned versions and check SHA-256 hashes before installing.

| Component | Used for | Licence | Source and pin |
|---|---|---|---|
| **Nordic** GTK, xfwm4 and metacity theme | window and GTK theme | GPL-3.0 | GitHub `EliverLara/Nordic`, pinned commit and SHA-256 in `scripts/install-assets.sh` |
| **Papirus** icon theme | icons | GPL-3.0 | Arch package `papirus-icon-theme` |
| **Phinger** cursors | mouse cursor | CC-BY-SA-4.0 | GitHub `phisch/phinger-cursors`. **Attribution required**, see below |
| **Vazirmatn** typeface | Persian text | SIL OFL 1.1 | GitHub `rastikerdar/vazirmatn`, pinned commit; AUR `vazirmatn-fonts` |
| **Inter** typeface | UI text | SIL OFL 1.1 (RFN) | Arch package `inter-font` |
| **JetBrains Mono Nerd Font** | terminal and code | SIL OFL 1.1 (no RFN) | Arch package `ttf-jetbrains-mono-nerd` |
| **Noto** fonts | fallback, Arabic | SIL OFL 1.1 | Arch package `noto-fonts`; AUR `noto-fonts-ar` (Arabic subset) |
| **Nerd Fonts Symbols** | prompt and panel icons | MIT | Arch package `ttf-nerd-fonts-symbols-mono` |
| **Colloid** (not installed by default) | considered alternative theme | GPL-3.0-or-later | GitHub `vinceliuice/Colloid-gtk-theme`; AUR packages |
| **Tela** icons (not installed by default) | considered alternative icons | GPL-3.0 | GitHub `vinceliuice/Tela-icon-theme` |

## Attribution

**Phinger cursors** are licensed CC-BY-SA-4.0. If you redistribute a copy of the cursor files, or a modified version, you must credit the author (Phisch), link to the licence, indicate changes, and license the result under CC-BY-SA-4.0 or a compatible licence. This project only installs the cursors on your own machine, and does not redistribute them.

**Nordic** is GPL-3.0. Its licence file is copied with the theme into `~/.local/share/themes/Nordic/LICENSE`.

## Not bundled

- **Wallpapers.** No wallpaper image is in this repository. The CachyOS wallpaper package has an empty licence field upstream, so its licence is unverified. See [assets/wallpapers/README.md](../assets/wallpapers/README.md).
- **Bibata cursors** were considered and rejected: the upstream release has no installable binary assets.

## Versions and checksums

The pinned version and SHA-256 for each downloaded theme and font are in `scripts/install-assets.sh`. To update one:

1. Pick the new upstream commit or release, and note its licence.
2. Download it and compute `sha256sum`.
3. Update the pin in `scripts/install-assets.sh`, then re-run `./scripts/install-assets.sh`.

A download that does not match its pin is never installed.
