#!/usr/bin/env bash
# Print the --dart-define flags for the mobile app. Public Supabase values only.
set -euo pipefail

# shellcheck source=common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

load_env
require_var SUPABASE_URL
require_var SUPABASE_PUBLISHABLE_KEY

if [[ -n "${SUPABASE_SERVICE_ROLE_KEY:-}" && "${SUPABASE_SERVICE_ROLE_KEY}" == "${SUPABASE_PUBLISHABLE_KEY}" ]]; then
  die "SUPABASE_SERVICE_ROLE_KEY must never equal the public key. Check your .env."
fi

printf -- '--dart-define=SUPABASE_URL=%s --dart-define=SUPABASE_PUBLISHABLE_KEY=%s' \
  "$SUPABASE_URL" "$SUPABASE_PUBLISHABLE_KEY"

# Optional MVP 7 values: crash reporting DSN (public identifier) and the
# hosted privacy-policy URL. Only appended when set in .env.
if [[ -n "${SENTRY_DSN:-}" ]]; then
  printf -- ' --dart-define=SENTRY_DSN=%s' "$SENTRY_DSN"
fi
if [[ -n "${PRIVACY_POLICY_URL:-}" ]]; then
  printf -- ' --dart-define=PRIVACY_POLICY_URL=%s' "$PRIVACY_POLICY_URL"
fi
printf '\n'
