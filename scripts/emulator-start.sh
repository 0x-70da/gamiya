#!/usr/bin/env bash
# Boot the headless Android emulator and wait until Android is fully booted.
set -euo pipefail

# shellcheck source=common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_cmd adb
require_cmd emulator
load_env

if ! ensure_kvm; then
  err "E2E NOT EXECUTED: the Android emulator needs a usable /dev/kvm."
  exit 1
fi

existing="$(running_emulator_id || true)"
if [[ -n "$existing" ]] && emulator_boot_completed "$existing"; then
  ok "Emulator $existing is already running and booted."
  echo "$existing"
  exit 0
fi

avd="$(avd_name || true)"
if [[ -z "$avd" ]]; then
  err "No AVD found. Create one (e.g. gamiya_avd, x86_64, API 35, google_apis) or set ANDROID_AVD_NAME in .env."
  exit 1
fi
if ! emulator -list-avds 2>/dev/null | grep -qx "$avd"; then
  err "AVD '$avd' not found. Available AVDs:"
  emulator -list-avds 2>/dev/null | sed 's/^/    /'
  exit 1
fi

if [[ -n "$existing" ]]; then
  warn "Emulator $existing is running but not fully booted yet; waiting for it instead of starting another."
else
  log "Starting AVD '$avd' headless..."
  log_file="${TMPDIR:-/tmp}/gamiya-emulator.log"
  nohup emulator -avd "$avd" \
    -no-window -no-audio -no-boot-anim -no-snapshot \
    -gpu swiftshader_indirect -netdelay none -netspeed full \
    >"$log_file" 2>&1 &
  log "Emulator process started (log: $log_file). Waiting for sys.boot_completed=1..."
fi

deadline=$((SECONDS + 300))
device=""
while ((SECONDS < deadline)); do
  device="$(running_emulator_id || true)"
  if [[ -n "$device" ]] && emulator_boot_completed "$device"; then
    ok "Emulator $device booted."
    echo "$device"
    exit 0
  fi
  sleep 3
done

err "Emulator did not boot within 300 seconds."
if [[ -f "${TMPDIR:-/tmp}/gamiya-emulator.log" ]]; then
  err "Last emulator log lines:"
  tail -n 30 "${TMPDIR:-/tmp}/gamiya-emulator.log" >&2 || true
fi
err "E2E NOT EXECUTED. Try 'pnpm emulator:stop' then 'pnpm emulator:start', or use a machine with working KVM."
exit 1
