#!/usr/bin/env bash
# Generate tests/types/database.ts, or verify it is up to date (--check).
set -euo pipefail

# shellcheck source=common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

mode="${1:-write}"
target="$ROOT_DIR/tests/types/database.ts"
tmp="$(mktemp "${TMPDIR:-/tmp}/gamiya-database-XXXXXX.ts")"
trap 'rm -f "$tmp"' EXIT

mkdir -p "$(dirname "$target")"
supabase_cli gen types typescript --schema public >"$tmp"

if [[ "$mode" == "--check" ]]; then
  if ! diff -u "$target" "$tmp"; then
    die "Generated Supabase types are out of date. Run 'pnpm types:gen' and commit tests/types/database.ts."
  fi
  ok "Generated Supabase types are up to date."
else
  mv "$tmp" "$target"
  ok "Wrote $target"
fi
