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

printf -- '--dart-define=SUPABASE_URL=%s --dart-define=SUPABASE_PUBLISHABLE_KEY=%s\n' \
  "$SUPABASE_URL" "$SUPABASE_PUBLISHABLE_KEY"
