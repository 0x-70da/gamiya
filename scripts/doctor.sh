#!/usr/bin/env bash
# Environment preflight. Fixes /dev/kvm permissions when possible.
set -uo pipefail

# shellcheck source=common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

failures=0
check() {
  local label="$1"
  shift
  if "$@" >/tmp/gamiya-doctor.out 2>/tmp/gamiya-doctor.err; then
    ok "$label"
  else
    err "$label"
    sed 's/^/    /' /tmp/gamiya-doctor.err | tail -n 3
    failures=$((failures + 1))
  fi
}

log "Gamiya environment check (Android-only; Chrome/Linux desktop warnings are ignored)"
echo

log "Toolchain"
for cmd in git flutter dart java docker node pnpm deno adb emulator; do
  check "$cmd is installed" command -v "$cmd"
done

if command -v flutter >/dev/null 2>&1; then
  ok "Flutter: $(flutter --version 2>/dev/null | head -n 1)"
fi
if command -v java >/dev/null 2>&1; then
  ok "Java: $(java -version 2>&1 | head -n 1)"
fi
if command -v node >/dev/null 2>&1; then
  ok "Node: $(node --version)"
fi
if command -v pnpm >/dev/null 2>&1; then
  ok "pnpm: $(pnpm --version)"
fi
if command -v deno >/dev/null 2>&1; then
  ok "Deno: $(deno --version 2>/dev/null | head -n 1)"
fi

echo
log "Android"
if [[ -n "${ANDROID_HOME:-}" || -n "${ANDROID_SDK_ROOT:-}" ]]; then
  ok "Android SDK env: ${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
else
  err "ANDROID_HOME / ANDROID_SDK_ROOT is not set"
  failures=$((failures + 1))
fi

if ensure_kvm; then
  :
else
  failures=$((failures + 1))
fi

if bash "$ROOT_DIR/scripts/ensure-android-ndk.sh"; then
  :
else
  failures=$((failures + 1))
fi

load_env
avd="$(avd_name || true)"
if [[ -n "$avd" ]]; then
  if emulator -list-avds 2>/dev/null | grep -qx "$avd"; then
    ok "AVD '$avd' exists"
  else
    err "AVD '$avd' (ANDROID_AVD_NAME) was not found in 'emulator -list-avds'"
    failures=$((failures + 1))
  fi
else
  err "No AVD found. Create one (e.g. gamiya_avd, x86_64, API 35, google_apis) or set ANDROID_AVD_NAME."
  failures=$((failures + 1))
fi

echo
log "Docker / Supabase"
check "Docker daemon is reachable" docker info
if [[ -x "$ROOT_DIR/node_modules/.bin/supabase" ]]; then
  ok "Supabase CLI: $("$ROOT_DIR/node_modules/.bin/supabase" --version 2>/dev/null | head -n 1)"
else
  err "Supabase CLI is not installed (run 'pnpm install')"
  failures=$((failures + 1))
fi

echo
log "Environment variables (.env)"
if [[ ! -f "$ROOT_DIR/.env" ]]; then
  err ".env is missing. Run: cp .env.example .env, start Supabase, then fill the printed values."
  failures=$((failures + 1))
else
  ok ".env exists"
  for var in SUPABASE_URL SUPABASE_PUBLISHABLE_KEY SUPABASE_SERVICE_ROLE_KEY; do
    if [[ -n "${!var:-}" ]]; then
      ok "$var is set"
    else
      err "$var is empty in .env (see .env.example)"
      failures=$((failures + 1))
    fi
  done
fi

echo
if [[ "$failures" -eq 0 ]]; then
  ok "Doctor is green. You can run 'pnpm check'."
  exit 0
fi
err "Doctor found $failures problem(s). Fix them above and re-run 'pnpm doctor'."
exit 1
