#!/usr/bin/env bash
# lib/xfconf.sh - apply xfconf properties from the tab-separated files in config/xfce4/xfconf/.
# Format: channel<TAB>property<TAB>type<TAB>value
#   type is bool|int|uint|double|string, or <base>[] for arrays with values separated by "|".
# Sourced via lib/common.sh.
# shellcheck shell=bash

# xfconf_ready - true when xfconfd answers on the session bus (i.e. we are inside XFCE)
xfconf_ready() {
  have xfconf-query || return 1
  xfconf-query -c xfwm4 -l >/dev/null 2>&1
}

# xfconf_set CHANNEL PROPERTY TYPE VALUE
xfconf_set() {
  local channel="$1" prop="$2" type="$3" value="$4" base item
  local -a args=() items=()
  if (( DRY_RUN )); then
    log_info "[dry-run] xfconf $channel $prop = $value"
    return 0
  fi
  if [[ "$type" == *'[]' ]]; then
    base="${type%'[]'}"
    IFS='|' read -r -a items <<< "$value"
    for item in "${items[@]}"; do
      args+=(-t "$base" -s "$item")
    done
    xfconf-query -c "$channel" -p "$prop" -n -a "${args[@]}" >/dev/null
  else
    xfconf-query -c "$channel" -p "$prop" -n -t "$type" -s "$value" >/dev/null
  fi
}

# apply_xfconf_tsv FILE - returns non-zero if any property failed
apply_xfconf_tsv() {
  local file="$1" channel prop type value failures=0
  [[ -f "$file" ]] || { log_err "missing $file"; return 1; }
  if (( DRY_RUN == 0 )) && ! xfconf_ready; then
    log_warn "xfconfd is not reachable; $(basename -- "$file") was not applied (run inside the XFCE session)"
    report_add WARN "xfconf not reachable, skipped $(basename -- "$file")"
    return 1
  fi
  local line rest
  # shellcheck disable=SC2094  # the loop only reads $file; xfconf_set writes to xfconfd, never to the file
  # shellcheck disable=SC2094  # the loop only reads $file; xfconf_set writes to xfconfd, never to the file
  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" == \#* ]] && continue
    # Split on tabs manually: `read` with IFS=TAB collapses empty fields (an empty value would shift columns).
    if [[ "$(tr -cd '\t' <<< "$line" | wc -c)" -ne 3 ]]; then
      log_warn "malformed line in $(basename -- "$file") (expected 4 tab-separated fields): $line"
      failures=$((failures + 1))
      continue
    fi
    channel="${line%%$'\t'*}"; rest="${line#*$'\t'}"
    prop="${rest%%$'\t'*}";    rest="${rest#*$'\t'}"
    type="${rest%%$'\t'*}";    value="${rest#*$'\t'}"
    if ! xfconf_set "$channel" "$prop" "$type" "$value"; then
      log_warn "failed to set $channel $prop"
      failures=$((failures + 1))
    fi
  done < "$file"
  if (( failures > 0 )); then
    report_add WARN "$failures xfconf properties failed in $(basename -- "$file")"
    return 1
  fi
  report_add OK "applied $(basename -- "$file")"
  return 0
}

# check_xfconf_value CHANNEL PROPERTY EXPECTED - used by doctor.sh
check_xfconf_value() {
  local actual
  actual="$(xfconf-query -c "$1" -p "$2" 2>/dev/null || true)"
  [[ "$actual" == "$3" ]]
}
