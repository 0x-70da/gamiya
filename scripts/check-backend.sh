#!/usr/bin/env bash
# Backend quality gate: local Supabase, migrations+seed, lint, pgTAP, types, TS, Vitest, Deno.
set -euo pipefail

# shellcheck source=common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_cmd pnpm
require_cmd docker
load_env

log "==> Local Supabase"
bash "$ROOT_DIR/scripts/ensure-supabase.sh"

log "==> Database reset (migrations + seed from zero)"
supabase_cli db reset

log "==> Database lint (plpgsql)"
supabase_cli db lint --level warning --fail-on warning

log "==> pgTAP database tests"
supabase_cli test db

log "==> Generated TypeScript types are up to date"
bash "$ROOT_DIR/scripts/gen-types.sh" --check

log "==> Backend lint + typecheck (tests/)"
bash "$ROOT_DIR/scripts/check-backend-lint.sh"

log "==> Vitest integration tests"
pnpm exec vitest run --config tests/vitest.config.ts

log "==> Deno Edge Functions"
mapfile -t deno_files < <(find "$ROOT_DIR/supabase/functions" -name '*.ts' -not -path '*/.git/*' 2>/dev/null || true)
if [[ "${#deno_files[@]}" -eq 0 ]]; then
  log "No Edge Functions yet (MVP 0). Deno lint/check/test skipped; the step activates automatically when .ts files are added."
else
  deno lint "$ROOT_DIR/supabase/functions"
  deno check "${deno_files[@]}"
  deno test --allow-none "$ROOT_DIR/supabase/functions"
fi

ok "Backend gate is green."
