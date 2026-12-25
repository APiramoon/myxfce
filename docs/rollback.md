# Rollback and restore

Every change this project makes to your home directory is recoverable. Packages are never removed by any script.

## What is backed up

Snapshots live in `~/.local/state/xfce-workstation/backups/`. Each one is a directory named `<timestamp>-<label>` containing:

- `tree/`: a copy of every managed path that existed before the snapshot
- `roots.tsv`: one line per managed path, `path<TAB>yes|no`, where `yes` means it existed
- `changes.log`: the files written, recorded as they are deployed
- `meta.txt`: the time, host, user, and detected XFCE version

The managed paths are listed in `lib/backup.sh` (`MANAGED_ROOTS`). They are:

`~/.config/{xfce4,Thunar,gtk-3.0,gtk-4.0,zsh,fontconfig,kitty,xdg-desktop-portal}`, `~/.config/starship.toml`, `~/.zshrc`, `~/.icons/default`, `~/.local/share/themes/Nordic`, the Phinger cursor directories, `~/.local/share/fonts/Vazirmatn`, the three proxy `.desktop` files, and `~/.local/bin/xfce-proxy`.

Personal data is **not** in this list and is never touched.

## Snapshot names

| Name | Meaning |
|---|---|
| `baseline` | link to the first snapshot ever taken: the state before your first install. Never overwritten. |
| `latest` | link to the most recent snapshot |
| `<ts>-install` | taken by `install.sh` |
| `<ts>-auto` | taken by a standalone `scripts/configure-*.sh` run |
| `<ts>-pre-restore` | taken automatically before any restore, so a restore can itself be undone |

Two snapshots created within the same second get different directory names (`-auto` and `-auto-2`). A snapshot is never written into an existing directory.

## Commands

```bash
./scripts/restore-backup.sh --list              # list snapshots
./scripts/restore-backup.sh --dry-run           # show what --baseline would do; change nothing
./scripts/restore-backup.sh --baseline          # default: back to the pre-install state
./scripts/restore-backup.sh --latest            # undo only the most recent change
./scripts/restore-backup.sh --backup <DIR>      # restore one specific snapshot
./install.sh --restore                          # same as --baseline
./uninstall.sh                                  # --baseline, with confirmation; removes no packages
```

For each managed path, a restore does one of two things:

- If the snapshot says it **existed**, the current path is replaced with the saved copy.
- If the snapshot says it **did not exist**, the path is removed, because the installer created it.

Only paths in `MANAGED_ROOTS` are touched. Anything you added yourself under those directories that was not there before the install is removed on `--baseline`. Copy anything you want to keep out first, or use `--latest` (which keeps the files that existed before the most recent change).

## Recommended first-time sequence

1. `./install.sh --dry-run`
2. `./install.sh`
3. Test. If you want to go back: `./scripts/restore-backup.sh --dry-run`, then `./scripts/restore-backup.sh --baseline`
4. Log out and back in

## Packages

Restores do not uninstall packages. To remove a package you installed, use `sudo pacman -Rns <name>` yourself after checking what depends on it (`pacman -Qi <name>`). The project never runs removal commands.

## Verifying a restore

After `--baseline`, check:

```bash
ls ~/.local/bin/xfce-proxy 2>/dev/null || echo "proxy toggle removed (expected)"
ls ~/Documents                          # personal files still there
```

A restore also reloads the XFCE settings daemon and panel, and rebuilds the font cache. Log out and back in to apply all settings completely.
