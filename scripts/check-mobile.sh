#!/usr/bin/env bash
# Mobile quality gate: format, analyze, riverpod lint, unit/widget tests, debug APK.
set -euo pipefail

# shellcheck source=common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_cmd flutter
require_cmd dart
load_env

if [[ ! -d "$ROOT_DIR/apps/mobile" ]]; then
  die "apps/mobile does not exist yet."
fi

defines="$(bash "$ROOT_DIR/scripts/dart-defines.sh")"

cd "$ROOT_DIR/apps/mobile"

log "==> dart format"
dart format --output=none --set-exit-if-changed .

log "==> flutter analyze --fatal-infos"
flutter analyze --fatal-infos

log "==> riverpod_lint (custom_lint)"
dart run custom_lint

log "==> flutter test"
flutter test

log "==> flutter build apk --debug"
# shellcheck disable=SC2086 # two flags, no spaces in values
flutter build apk --debug $defines

ok "Mobile gate is green."
