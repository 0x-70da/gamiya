#!/usr/bin/env bash
# Mobile quality gate: codegen, l10n, format, analyze (incl. riverpod_lint),
# and unit/widget tests. APK builds run in GitHub Actions to avoid Codespace disk use.
set -euo pipefail

# shellcheck source=common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_cmd flutter
require_cmd dart

if [[ ! -d "$ROOT_DIR/apps/mobile" ]]; then
  die "apps/mobile does not exist yet."
fi

cd "$ROOT_DIR/apps/mobile"

log "==> flutter gen-l10n"
flutter gen-l10n

log "==> dart run build_runner build"
dart run build_runner build

log "==> committed generated files are up to date"
dirty="$(git -C "$ROOT_DIR" status --porcelain --untracked-files=all -- \
  apps/mobile/lib/l10n/generated \
  ':(glob)apps/mobile/**/*.g.dart' \
  ':(glob)apps/mobile/**/*.freezed.dart')"
if [[ -n "$dirty" ]]; then
  err "Generated Flutter files are out of date with their sources:"
  printf '%s\n' "$dirty"
  die "Regenerate and commit them: cd apps/mobile && flutter gen-l10n && dart run build_runner build"
fi
ok "Generated Flutter files are up to date."

log "==> dart format"
dart format --output=none --set-exit-if-changed .

log "==> flutter analyze --fatal-infos --verbose (includes riverpod_lint)"
flutter analyze --fatal-infos --verbose

log "==> flutter test"
flutter test

ok "Mobile checks are green (APK builds run in GitHub Actions)."
