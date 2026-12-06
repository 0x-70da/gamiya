#!/usr/bin/env bash
# Stop any running Android emulator attached to adb.
set -euo pipefail

# shellcheck source=common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_cmd adb

ids="$(adb devices 2>/dev/null | awk '/^emulator-[0-9]+[[:space:]]+device$/{print $1}')"
if [[ -z "$ids" ]]; then
  log "No Android emulator is running."
  exit 0
fi

for id in $ids; do
  log "Stopping $id..."
  adb -s "$id" emu kill >/dev/null 2>&1 || true
done

for _ in $(seq 1 20); do
  if [[ -z "$(running_emulator_id || true)" ]]; then
    ok "Emulator stopped."
    exit 0
  fi
  sleep 1
done

warn "Emulator did not stop within 20s; remaining: $(running_emulator_id || true)"
