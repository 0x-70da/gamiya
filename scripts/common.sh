#!/usr/bin/env bash
# Shared helpers for Gamiya scripts. Source this file, do not execute it.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

readonly C_RESET='\033[0m'
readonly C_BLUE='\033[1;34m'
readonly C_YELLOW='\033[1;33m'
readonly C_RED='\033[1;31m'
readonly C_GREEN='\033[1;32m'

log() { printf "${C_BLUE}[gamiya]${C_RESET} %s\n" "$*"; }
ok() { printf "${C_GREEN}[gamiya][ok]${C_RESET} %s\n" "$*"; }
warn() { printf "${C_YELLOW}[gamiya][warn]${C_RESET} %s\n" "$*" >&2; }
err() { printf "${C_RED}[gamiya][error]${C_RESET} %s\n" "$*" >&2; }
die() {
  err "$*"
  exit 1
}

# Load the gitignored root .env if it exists. Values are plain KEY=value lines.
load_env() {
  if [[ -f "$ROOT_DIR/.env" ]]; then
    set -a
    # shellcheck disable=SC1091
    . "$ROOT_DIR/.env"
    set +a
  fi
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "Missing required command: $1. See AGENTS.md section 3."
}

require_var() {
  local name="$1"
  if [[ -z "${!name:-}" ]]; then
    die "Missing env var $name. Copy .env.example to .env and fill it from 'pnpm supabase:start' output."
  fi
}

# The x86_64 emulator needs /dev/kvm. Codespaces resets the permissions on restart.
ensure_kvm() {
  if [[ ! -e /dev/kvm ]]; then
    err "/dev/kvm is missing. The x86_64 Android emulator cannot run in this environment."
    err "E2E will not be executed. Continue with backend + widget tests, or use a runner with KVM (MVP 7 CI)."
    return 1
  fi
  if [[ -r /dev/kvm && -w /dev/kvm ]]; then
    ok "/dev/kvm is readable and writable."
    return 0
  fi
  warn "/dev/kvm exists but is not readable/writable by $(id -un). Trying: sudo chmod 666 /dev/kvm"
  if sudo -n chmod 666 /dev/kvm 2>/dev/null; then
    if [[ -r /dev/kvm && -w /dev/kvm ]]; then
      ok "/dev/kvm permissions fixed."
      return 0
    fi
  fi
  err "Could not fix /dev/kvm automatically (sudo may need a password)."
  err "Run manually: sudo chmod 666 /dev/kvm    then re-run this script."
  err "If /dev/kvm is still unusable, the emulator/e2e cannot run here."
  return 1
}

supabase_cli() {
  if [[ ! -x "$ROOT_DIR/node_modules/.bin/supabase" ]]; then
    die "Supabase CLI is not installed. Run 'pnpm install' from the repo root."
  fi
  "$ROOT_DIR/node_modules/.bin/supabase" "$@"
}

avd_name() {
  local configured="${ANDROID_AVD_NAME:-}"
  if [[ -n "$configured" ]]; then
    printf '%s\n' "$configured"
    return 0
  fi
  emulator -list-avds 2>/dev/null | sed '/^$/d' | head -n 1
}

running_emulator_id() {
  adb devices 2>/dev/null | awk '/^emulator-[0-9]+[[:space:]]+device$/{print $1; exit}'
}

emulator_boot_completed() {
  local id="$1"
  [[ "$(adb -s "$id" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]]
}
