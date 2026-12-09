#!/usr/bin/env bash
# Mobile quality gate: codegen, l10n, format, analyze (incl. riverpod_lint),
# unit/widget tests, debug APK.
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

log "==> Stop idle Gradle daemons before analysis"
./android/gradlew --stop

log "==> flutter analyze --fatal-infos --verbose (includes riverpod_lint)"
flutter analyze --fatal-infos --verbose

log "==> flutter test"
flutter test

log "==> Android NDK"
bash "$ROOT_DIR/scripts/ensure-android-ndk.sh"

log "==> flutter build apk --debug"
# shellcheck disable=SC2086 # two flags, no spaces in values
flutter build apk --debug $defines

log "==> Stop Gradle daemons after the build"
./android/gradlew --stop

ok "Mobile gate is green."
