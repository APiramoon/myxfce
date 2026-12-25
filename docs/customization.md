# Customization

Everything the desktop looks and behaves like is a file in `config/`. Edit the file, then re-run the matching script. Re-runs are idempotent: unchanged files are left alone and changed ones are backed up first.

| To change | Edit | Apply with |
|---|---|---|
| Window manager, theme, fonts, cursor (xfconf) | `config/xfce4/xfconf/xfwm4.tsv`, `xsettings.tsv`, … | `scripts/configure-xfce.sh` |
| Panel layout | `config/xfce4/xfconf/xfce4-panel.tsv` | `scripts/configure-panel.sh` |
| Keyboard shortcuts | `config/xfce4/xfconf/xfce4-keyboard-shortcuts.tsv` | `scripts/configure-shortcuts.sh` |
| Whisker menu | `config/xfce4/panel/whiskermenu-1.rc` | `scripts/configure-panel.sh` |
| Terminal palette | `config/kitty/kitty.conf`, `xfce-workstation-theme.conf` | `scripts/configure-terminal.sh` |
| Shell | `config/zsh/conf.d/*.zsh` | `scripts/configure-zsh.sh` |
| Prompt | `config/starship/starship.toml` | `scripts/configure-zsh.sh` |
| Packages | `packages/*.txt` | `scripts/install-packages.sh` |
| Power and lid | `config/xfce4/xfconf/xfce4-power-manager.tsv` | `scripts/configure-power.sh` |

To apply a whole change set at once, run `./install.sh --no-packages`.

## The xfconf table format

Each `*.tsv` file has one setting per line, with four tab-separated fields:

```
channel<TAB>property<TAB>type<TAB>value
```

- `type` is one of `bool`, `int`, `uint`, `double`, `string`, or an array type (`string[]`, `int[]`, …). Array values are separated with `|`.
- Lines starting with `#` and blank lines are ignored.
- An empty value is allowed (for example `string` with nothing after the last tab). The parser keeps the column.
- A line with the wrong number of fields is reported, and the rest of the file is still applied.

To find the property names for a setting you like, set it in the GUI and then read it back:

```bash
xfconf-query -c xfwm4 -l -v          # list every property of a channel with its value
xfconf-query -c xsettings -p /Net/ThemeName
```

## Palette

The palette is graphite (base), lighter graphite surfaces, cyan accent, muted violet secondary, soft-white text, and muted grey. The same colours are used in the Nordic theme, `kitty`, and the starship prompt. To change the accent, update the Nordic-derived values in `config/xfce4/xfconf/xsettings.tsv` and `config/kitty/xfce-workstation-theme.conf` together.

## Panel

The panel is one top bar. Its items, by position:

- Left: Whisker menu (launcher), pager (workspaces)
- Centre: tasklist
- Right: system tray, PulseAudio, power manager, the proxy indicator, CPU graph, clipboard manager, clock, and the actions (log out, lock) menu

Plugin IDs are fixed (1 to 11) in `xfce4-panel.tsv`. To add a plugin, add a new ID to `plugin-ids` and define `/plugins/plugin-<id>` with its type. Keep the IDs unique.

## Workspaces

Four workspaces are used: Main/General, Development, Administration, Monitoring/Research. xfconf does not store the workspace names directly. Rename them in the pager (right-click, Workspace Settings). The names are then synced by xfsettingsd.

## Keyboard shortcuts

The table uses two channels:

- `/xfwm4/custom/<key>`: window-manager actions. The value is an xfwm4 action name such as `workspace_1_key` or `tile_left_key`. These names come from xfwm4's `settings.c`.
- `/commands/custom/<key>`: commands run by xfce4-keyboard. The value is the command line.

The table uses Super for workspace and window actions, Super+Alt+P for the proxy toggle, and XF86 keys for hardware keys. Keep keys unique: `tests/run-tests.sh` fails on a duplicate.

## Changing the proxy endpoints

The endpoints are constants at the top of `config/bin/xfce-proxy` (`HTTP_PROXY_URL` and `SOCKS_PROXY_URL`). The defaults are the tethering proxy used during setup. Change them there, then run `scripts/configure-proxy.sh`. The proxy stays OFF until you switch it on.

## Wallpaper

No wallpaper is bundled. The installer keeps any wallpaper you already set. It replaces the value only when it is empty or points to a default system wallpaper. To pick one, use the desktop's right-click menu, Desktop Settings. See [assets/wallpapers/README.md](../assets/wallpapers/README.md) for licence notes on the CachyOS wallpapers.

## Fonts

Fonts are configured in `config/fontconfig/fonts.conf` (fallback order) and in `scripts/configure-fonts.sh` (UI and monospace names). To change the monospace font, update `/Gtk/MonospaceFontName` in `xsettings.tsv` and the `font_family` line in `config/kitty/kitty.conf`.

## Adding a zsh alias or function

Add a file to `config/zsh/functions/` (one function per file, named after the function, body only: it is autoloaded) or edit a numbered file in `config/zsh/conf.d/`. Numbers set the load order: `00` environment, `05` function path, `10` options and history, `15` completion, `20` highlighting colours, `25` prompt, `30`-`44` aliases, `45` tools, `50` proxy, `90` plugins.

zsh has no abbreviation expansion, so the git, pacman and docker shortcuts are plain aliases. Your own personal settings belong in `~/.config/zsh/conf.d/99-local.zsh` (not managed by this project) or above the managed block in `~/.zshrc`.
