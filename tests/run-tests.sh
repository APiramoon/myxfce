#!/usr/bin/env bash
# tests/run-tests.sh - static and behavioural tests that run WITHOUT an Arch/XFCE system.
# Live behaviour (XFCE rendering, pacman installs, NVIDIA, suspend/resume) must be tested on the
# target machine; see docs/troubleshooting.md "Manual test checklist".
# shellcheck disable=SC2015  # 'test && pass || fail' is intentional: pass/fail always return 0
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PASS=0; FAIL=0; SKIP=0
pass() { PASS=$((PASS+1)); printf '  PASS  %s\n' "$1"; }
fail() { FAIL=$((FAIL+1)); printf '  FAIL  %s\n' "$1"; }
skip() { SKIP=$((SKIP+1)); printf '  SKIP  %s\n' "$1"; }
check() { local desc="$1"; shift; if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi; }

SHELL_FILES=(install.sh uninstall.sh update.sh doctor.sh scripts/*.sh lib/*.sh config/bin/xfce-proxy tests/run-tests.sh)

echo "== 1. Bash syntax =="
for f in "${SHELL_FILES[@]}"; do check "bash -n $f" bash -n "$f"; done

echo "== 2. Shellcheck =="
SC=""
if command -v shellcheck >/dev/null 2>&1; then SC=shellcheck
elif [[ -x /tmp/qa/scpy/bin/shellcheck ]]; then SC=/tmp/qa/scpy/bin/shellcheck
fi
if [[ -n "$SC" ]]; then
  check "shellcheck (warning level, sourced files followed)" "$SC" -x -S warning "${SHELL_FILES[@]}"
else
  skip "shellcheck not installed (pip install shellcheck-py)"
fi

echo "== 3. Executable bits =="
for f in install.sh uninstall.sh update.sh doctor.sh scripts/*.sh config/bin/xfce-proxy; do
  check "executable $f" test -x "$f"
done

echo "== 4. Configuration files: structure and validity =="
if python3 - <<'PY'
import configparser, glob, re, sys, tomllib, xml.etree.ElementTree as ET
errors = []
# xfconf tables: channel, property, type, value
types = {"bool", "int", "uint", "double", "string", "bool[]", "int[]", "uint[]", "string[]", "double[]"}
seen_pairs = {}
for path in sorted(glob.glob("config/xfce4/xfconf/*.tsv")):
    for n, line in enumerate(open(path, encoding="utf-8"), 1):
        if not line.strip() or line.startswith("#"):
            continue
        parts = line.rstrip("\n").split("\t")
        if len(parts) != 4:
            errors.append(f"{path}:{n}: expected 4 tab-separated fields, got {len(parts)}")
            continue
        channel, prop, typ, value = parts
        if typ not in types:
            errors.append(f"{path}:{n}: unknown type {typ}")
        if typ == "bool" and value not in ("true", "false"):
            errors.append(f"{path}:{n}: bool value must be true/false")
        if typ in ("int", "uint") and not re.fullmatch(r"-?\d+", value):
            errors.append(f"{path}:{n}: {typ} value must be an integer: {value}")
        if not prop.startswith("/"):
            errors.append(f"{path}:{n}: property must start with /")
        key = (channel, prop)
        if key in seen_pairs:
            errors.append(f"{path}:{n}: duplicate {channel} {prop} (also at {seen_pairs[key]})")
        seen_pairs[key] = f"{path}:{n}"
# keyboard shortcut keys must be unique
keys = [k for (c, k) in seen_pairs if c == "xfce4-keyboard-shortcuts"]
if len(keys) != len(set(keys)):
    errors.append("duplicate keyboard shortcut keys")
# the panel must reference exactly plugins 1..11 and each must be defined
panel = open("config/xfce4/xfconf/xfce4-panel.tsv", encoding="utf-8").read()
ids = re.search(r"plugin-ids\tint\[\]\t([0-9|]+)", panel).group(1).split("|")
for pid in ids:
    if f"/plugins/plugin-{pid}\t" not in panel:
        errors.append(f"panel plugin-{pid} listed but not defined")
# TOML
try:
    tomllib.load(open("config/starship/starship.toml", "rb"))
except Exception as e:
    errors.append(f"starship.toml: {e}")
# XML
for xml in ["config/Thunar/uca.xml", "config/fontconfig/fonts.conf"]:
    try:
        ET.parse(xml)
    except Exception as e:
        errors.append(f"{xml}: {e}")
# desktop entries
for d in glob.glob("config/applications/*.desktop"):
    cp = configparser.ConfigParser(interpolation=None, strict=False)
    cp.optionxform = str
    try:
        cp.read(d, encoding="utf-8")
        if "Desktop Entry" not in cp or "Exec" not in cp["Desktop Entry"]:
            errors.append(f"{d}: missing Desktop Entry/Exec")
    except Exception as e:
        errors.append(f"{d}: {e}")
# ini files
for ini in ["config/gtk-3.0/settings.ini", "config/gtk-4.0/settings.ini"]:
    cp = configparser.ConfigParser(interpolation=None)
    try:
        cp.read(ini)
        if "Settings" not in cp:
            errors.append(f"{ini}: missing [Settings]")
    except Exception as e:
        errors.append(f"{ini}: {e}")
for e in errors:
    print("ERROR:", e)
sys.exit(1 if errors else 0)
PY
then pass "xfconf tables, panel layout, TOML, XML, desktop entries and ini files are valid"
else fail "configuration validity (see ERROR lines above)"
fi

echo "== 5. Packages lists =="
check "essential.txt exists" test -f packages/essential.txt
check "recommended.txt exists" test -f packages/recommended.txt
check "optional.txt exists" test -f packages/optional.txt
DUP="$(cat packages/*.txt | sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | sed '/^$/d' | sort | uniq -d)"
if [[ -z "$DUP" ]]; then pass "no package listed twice across lists"; else fail "duplicated packages: $DUP"; fi
BAD="$(cat packages/*.txt | sed -e 's/#.*//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' | sed '/^$/d' | sed 's/^aur://' | grep -vE '^[a-z0-9@._+-]+$' || true)"
if [[ -z "$BAD" ]]; then pass "all package names are syntactically valid pacman names"; else fail "invalid package names: $BAD"; fi
COMPETE="$(grep -hvE '^[[:space:]]*(#|$)' packages/*.txt | grep -iE '^(aur:)?(rofi|ulauncher|xscreensaver|tide|pure-prompt)' || true)"
if [[ -z "$COMPETE" ]]; then
  pass "no competing launcher, locker or prompt is installed"
else
  fail "competing package listed: $COMPETE"
fi

echo "== 6. Safety rules in code =="
check "no pacman -Sy/-Syu executed by scripts" bash -c "! grep -RInE '^[[:space:]]*(sudo |run |if |! )*(sudo )?pacman -S[yu]' install.sh uninstall.sh update.sh doctor.sh scripts lib"
check "no 'curl ... | sh/bash' anywhere" bash -c "! grep -RInE 'curl[^|]*\\|[[:space:]]*(sudo )?(ba)?sh' install.sh uninstall.sh update.sh doctor.sh scripts lib config"
check "no pacman.conf edits" bash -c "! grep -RInE '(>|>>|tee|sed -i|cp|mv|install) [^#]*pacman\\.conf' scripts lib install.sh uninstall.sh update.sh doctor.sh"
check "no NVIDIA / bootloader / kernel writes" bash -c "! grep -RInE '(/etc/modprobe|grub|limine|/etc/default|nvidia-xconfig|kernel-params|/boot)' scripts lib install.sh | grep -vE 'NVIDIA_DRIVER|nvidia-smi|not modified|never|no NVIDIA|does not|Never|not change|detect'"
check "installer refuses root" bash -c "grep -q 'EUID == 0' install.sh"
check "pacman installs always run via sudo (never silently as user)" bash -c "! grep -RInE '^[[:space:]]*(run |if |! )*pacman -S' scripts lib install.sh"

echo "== 7. Behavioural tests in a throwaway HOME =="
FAKE="$(mktemp -d)"
trap 'rm -rf "$FAKE"' EXIT
export HOME="$FAKE"
export XDG_STATE_HOME="$FAKE/.local/state"
mkdir -p "$HOME/.config/fish" "$HOME/Documents" "$HOME/.config/xfce4/xfconf/xfce-perchannel-xml"
echo 'set -g user_marker original' > "$HOME/.config/fish/config.fish"
echo '<channel name="xfwm4"/>' > "$HOME/.config/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml"
echo 'personal' > "$HOME/Documents/notes.txt"
BEFORE="$(cd "$HOME" && find . -type f -print0 | sort -z | xargs -0 sha256sum)"

# 7a. dry-run changes nothing
./install.sh --dry-run --no-packages >/dev/null 2>&1 || true
AFTER_DRY="$(cd "$HOME" && find . -type f -print0 | sort -z | xargs -0 sha256sum)"
if [[ "$BEFORE" == "$AFTER_DRY" ]]; then pass "dry-run leaves the home directory byte-identical"; else fail "dry-run modified files"; fi

# 7b. real configuration run (no packages, no network assets) + idempotency
./scripts/configure-fish.sh >/dev/null 2>&1
./scripts/configure-proxy.sh >/dev/null 2>&1
./scripts/configure-terminal.sh >/dev/null 2>&1
./scripts/configure-fonts.sh >/dev/null 2>&1
./scripts/configure-gtk.sh >/dev/null 2>&1
SECOND="$(./scripts/configure-fish.sh 2>&1; ./scripts/configure-proxy.sh 2>&1; ./scripts/configure-terminal.sh 2>&1; ./scripts/configure-gtk.sh 2>&1)"
if grep -q 'wrote ' <<< "$SECOND"; then fail "re-run rewrote files (not idempotent)"; else pass "re-run is idempotent (no file rewritten)"; fi
[[ -f "$HOME/.config/fish/conf.d/40-git.fish" ]] && pass "fish conf.d deployed" || fail "fish conf.d missing"
[[ -x "$HOME/.local/bin/xfce-proxy" ]] && pass "proxy toggle installed and executable" || fail "proxy toggle missing"

# 7c. proxy is OFF by default and reversible
[[ "$("$HOME/.local/bin/xfce-proxy" status | cut -d' ' -f2)" == off ]] && pass "proxy defaults to OFF" || fail "proxy not OFF by default"
"$HOME/.local/bin/xfce-proxy" on >/dev/null 2>&1
[[ "$("$HOME/.local/bin/xfce-proxy" status | cut -d' ' -f2)" == on ]] && pass "proxy switches ON" || fail "proxy did not switch ON"
GENMON_OUT="$("$HOME/.local/bin/xfce-proxy" genmon 2>/dev/null || true)"
if grep -q 'PX on' <<< "$GENMON_OUT"; then pass "genmon shows ON"; else fail "genmon ON output wrong"; fi
"$HOME/.local/bin/xfce-proxy" off >/dev/null 2>&1
[[ "$("$HOME/.local/bin/xfce-proxy" status | cut -d' ' -f2)" == off ]] && pass "proxy switches OFF again (reversible)" || fail "proxy OFF failed"

# 7d. snapshot + restore returns to the pre-install state, personal files untouched
./scripts/restore-backup.sh --baseline >/dev/null 2>&1 || true
[[ -f "$HOME/.local/bin/xfce-proxy" ]] && fail "restore did not remove files created by install" || pass "restore removed files created by install"
[[ "$(cat "$HOME/.config/fish/config.fish")" == 'set -g user_marker original' ]] && pass "restore returned config.fish to its original content" || fail "config.fish not restored"
[[ "$(cat "$HOME/Documents/notes.txt")" == personal ]] && pass "personal files untouched by install and restore" || fail "personal file changed"
[[ "$(cat "$HOME/.config/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml")" == '<channel name="xfwm4"/>' ]] && pass "xfconf XML restored" || fail "xfconf XML not restored"

echo "== 7b. Regression tests =="
# R1: two snapshots with the same label in the same second must not share a directory,
#     and the baseline must keep describing the pre-install state.
REG="$(mktemp -d)"
(
  export HOME="$REG/home" XDG_STATE_HOME="$REG/state"
  mkdir -p "$HOME/.config/fish"; echo x > "$HOME/.config/fish/config.fish"
  bash -c 'set -Eeuo pipefail; source "$0/lib/common.sh"; backup_snapshot auto; mkdir -p "$HOME/.local/bin"; echo t > "$HOME/.local/bin/xfce-proxy"; backup_snapshot auto' "$ROOT" >/dev/null 2>&1
  B="$XDG_STATE_HOME/xfce-workstation/backups"
  [[ "$(find "$B" -maxdepth 1 -name '*-auto*' | wc -l)" -eq 2 ]]
  grep -qP '^\.local/bin/xfce-proxy\tno$' "$B/baseline/roots.tsv"
) && pass "same-second snapshots do not collide; baseline still says xfce-proxy did not exist" \
  || fail "snapshot collision: baseline was overwritten"
rm -rf "$REG"

# R2: TSV with an empty value keeps its columns; comments are skipped; malformed lines fail loudly
TSVOUT="$(
  bash -c '
    set -Eeuo pipefail
    source "$0/lib/common.sh"; DRY_RUN=1
    xfconf_ready(){ return 0; }
    xfconf_set(){ printf "SET|%s|%s|%s|[%s]\n" "$1" "$2" "$3" "$4"; }
    f=$(mktemp); printf "# c\n\nxfce4-session\t/general/LockCommand\tstring\t\nbad\tline\n" > "$f"
    apply_xfconf_tsv "$f" 2>&1 || true; rm -f "$f"' "$ROOT" 2>&1
)"
if grep -qF 'SET|xfce4-session|/general/LockCommand|string|[]' <<< "$TSVOUT" \
   && grep -qi 'malformed' <<< "$TSVOUT"; then
  pass "xfconf TSV: empty values keep their column, comments skipped, malformed lines reported"
else
  fail "xfconf TSV parsing: $TSVOUT"
fi

# R3: every shortcut command that is a proxy action exists in the proxy script
if grep -q 'xfce-proxy toggle' config/xfce4/xfconf/xfce4-keyboard-shortcuts.tsv \
   && grep -qE '^\s*(toggle|on|off|status|genmon)\)' config/bin/xfce-proxy; then
  pass "shortcut 'xfce-proxy toggle' is a supported proxy action"
else
  fail "shortcut references a proxy action the script does not implement"
fi

echo "== 8. Fish syntax (only when fish is installed) =="
if command -v fish >/dev/null 2>&1; then
  for f in config/fish/config.fish config/fish/conf.d/*.fish config/fish/functions/*.fish; do
    check "fish --no-execute $f" fish --no-execute "$f"
  done
else
  skip "fish not installed here: Fish syntax is verified on the target (fish --no-execute)"
fi

echo
echo "summary: $PASS passed, $FAIL failed, $SKIP skipped"
(( FAIL == 0 ))
