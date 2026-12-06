#!/usr/bin/env bash
# Lint + typecheck the backend TypeScript tests. Also used by pnpm lint:backend.
set -euo pipefail

# shellcheck source=common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_cmd pnpm

pnpm exec prettier --check "tests/**/*.{ts,js,json}" "*.json"
pnpm exec eslint tests --max-warnings 0
pnpm exec tsc -p tests/tsconfig.json --noEmit
ok "Backend TypeScript lint/typecheck is clean."
