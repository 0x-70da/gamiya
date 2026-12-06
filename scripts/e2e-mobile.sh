#!/usr/bin/env bash
# Mobile e2e: reset DB, boot the headless emulator, adb-reverse Supabase, run integration_test.
set -euo pipefail

# shellcheck source=common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_cmd adb
require_cmd flutter
load_env

if [[ ! -d "$ROOT_DIR/apps/mobile" ]]; then
  die "apps/mobile does not exist yet."
fi

log "Ensuring local Supabase is up..."
bash "$ROOT_DIR/scripts/ensure-supabase.sh"

log "Resetting local database (migrations + seed)..."
supabase_cli db reset

if ! device="$(bash "$ROOT_DIR/scripts/emulator-start.sh" | tail -n 1)"; then
  err "E2E NOT EXECUTED: the emulator is unavailable (see above)."
  exit 1
fi
device="$(printf '%s' "$device" | tr -d '\r' | tail -n 1)"
if [[ ! "$device" =~ ^emulator-[0-9]+$ ]]; then
  # emulator-start.sh prints human logs before the device id; recover it from adb.
  device="$(running_emulator_id || true)"
fi
if [[ -z "$device" ]]; then
  err "E2E NOT EXECUTED: no booted emulator found."
  exit 1
fi

api_url="$(supabase_cli status -o env 2>/dev/null | awk -F= '/^API_URL=/{gsub(/"/, "", $2); print $2; exit}')"
port="$(printf '%s' "${api_url:-http://127.0.0.1:54321}" | sed -E 's#.*:([0-9]+)/?$#\1#')"
port="${port:-54321}"
log "Forwarding emulator tcp:$port -> host tcp:$port"
adb -s "$device" reverse "tcp:$port" "tcp:$port"

bash "$ROOT_DIR/scripts/ensure-android-ndk.sh"

defines="$(bash "$ROOT_DIR/scripts/dart-defines.sh")"
log "Running integration_test on $device..."
cd "$ROOT_DIR/apps/mobile"
# shellcheck disable=SC2086 # defines are two shell flags and contain no spaces
flutter test integration_test --device-id "$device" $defines
