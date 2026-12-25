#!/usr/bin/env bash
# lib/detect.sh - hardware, software and session detection. Nothing here changes the system.
# Sourced via lib/common.sh.
# shellcheck shell=bash
# shellcheck disable=SC2034  # these are globals consumed by the scripts that source this file

detect_os() {
  OS_ID="unknown"; OS_ID_LIKE=""; OS_PRETTY="unknown"
  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    OS_ID="${ID:-unknown}"
    OS_ID_LIKE="${ID_LIKE:-}"
    OS_PRETTY="${PRETTY_NAME:-unknown}"
  fi
  IS_CACHYOS=0; IS_ARCH_COMPAT=0
  [[ "$OS_ID" == cachyos ]] && IS_CACHYOS=1
  if [[ "$OS_ID" == cachyos || "$OS_ID" == arch || " $OS_ID_LIKE " == *" arch "* ]]; then
    IS_ARCH_COMPAT=1
  fi
}

detect_xfce() {
  XFCE_VERSION_DETECTED=""
  if have xfce4-session; then
    XFCE_VERSION_DETECTED="$(xfce4-session --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n1 || true)"
  fi
}

detect_session() {
  SESSION_TYPE="${XDG_SESSION_TYPE:-unknown}"
  SESSION_DESKTOP="${XDG_CURRENT_DESKTOP:-}"
  SESSION_X11_OK=0
  if [[ -n "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" && "$SESSION_TYPE" != wayland ]]; then
    SESSION_X11_OK=1
  fi
  SESSION_XFCE_RUNNING=0
  if pgrep -x xfce4-panel >/dev/null 2>&1; then SESSION_XFCE_RUNNING=1; fi
}

detect_gpu() {
  GPU_LINES="$(lspci 2>/dev/null | grep -iE 'vga|3d controller|display controller' || true)"
  HAS_NVIDIA=0; HAS_INTEL_GPU=0
  if grep -qi 'nvidia' <<< "$GPU_LINES"; then HAS_NVIDIA=1; fi
  if grep -qi 'intel' <<< "$GPU_LINES"; then HAS_INTEL_GPU=1; fi
  NVIDIA_DRIVER=""
  if (( HAS_NVIDIA )) && have nvidia-smi; then
    NVIDIA_DRIVER="$(nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>/dev/null | head -n1 || true)"
  fi
}

detect_cpu() {
  CPU_VENDOR="$(lscpu 2>/dev/null | sed -n 's/^Vendor ID: *//p' | head -n1 || true)"
  CPU_VENDOR="${CPU_VENDOR:-unknown}"
}

detect_disk() {
  FREE_KIB_HOME="$(df -Pk "$HOME" 2>/dev/null | awk 'NR==2 {print $4}' || echo 0)"
  FREE_KIB_HOME="${FREE_KIB_HOME:-0}"
}

detect_network() {
  NET_OK=0
  if have curl && curl -fsS --max-time 8 -o /dev/null https://archlinux.org/ 2>/dev/null; then
    NET_OK=1
  fi
}

detect_hardware_extras() {
  HAS_BATTERY=0; HAS_KBD_BACKLIGHT=0; HAS_BACKLIGHT=0
  if compgen -G '/sys/class/power_supply/BAT*' >/dev/null; then HAS_BATTERY=1; fi
  if compgen -G '/sys/class/backlight/*' >/dev/null; then HAS_BACKLIGHT=1; fi
  if compgen -G '/sys/class/leds/*kbd_backlight*' >/dev/null; then HAS_KBD_BACKLIGHT=1; fi
  BLUETOOTH_CONTROLLER=0
  if compgen -G '/sys/class/bluetooth/hci*' >/dev/null; then BLUETOOTH_CONTROLLER=1; fi
}

detect_helpers() {
  AUR_HELPER=""
  if have yay; then AUR_HELPER="yay"
  elif have paru; then AUR_HELPER="paru"
  fi
}

# Package queries (pacman is the only supported package backend)
pkg_installed() { pacman -Qq "$1" >/dev/null 2>&1; }
pkg_in_repos()  { pacman -Si "$1" >/dev/null 2>&1; }

detect_all() {
  detect_os
  detect_xfce
  detect_session
  detect_gpu
  detect_cpu
  detect_disk
  detect_hardware_extras
  detect_helpers
}
