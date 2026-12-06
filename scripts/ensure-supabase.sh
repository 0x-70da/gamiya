#!/usr/bin/env bash
# Idempotently start the local Supabase stack. Safe to run repeatedly.
set -euo pipefail

# shellcheck source=common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_cmd docker
require_cmd pnpm
load_env

if ! docker info >/dev/null 2>&1; then
  die "Docker daemon is not reachable. Start Docker (or the Codespace docker-in-docker feature) and retry."
fi

if supabase_cli status >/dev/null 2>&1; then
  ok "Local Supabase is already running."
else
  log "Starting local Supabase (first run pulls images and can take a few minutes)..."
  supabase_cli start
fi

# Never echo `supabase status` verbatim: it contains the local JWT/secret keys.
status_json="$(supabase_cli status -o json 2>/dev/null || true)"
if [[ -n "$status_json" ]]; then
  STATUS_JSON="$status_json" node -e '
    const s = JSON.parse(process.env.STATUS_JSON);
    const pick = { "API URL": "API_URL", "DB URL": "DB_URL", "Mailpit": "MAILPIT_URL" };
    for (const [label, key] of Object.entries(pick)) {
      if (s[key]) console.log(`  ${label}: ${s[key]}`);
    }
  '
fi
ok "Supabase is running. Copy the keys you need from 'supabase status' into .env (see .env.example)."

