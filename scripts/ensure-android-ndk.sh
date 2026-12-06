#!/usr/bin/env bash
# Make the Android NDK that Flutter requires available to Gradle.
#
# Flutter 3.50 provisions an NDK for every Android build (see
# FlutterPluginUtils.forceNdkDownload). The Codespace root filesystem is too
# small for it, while /tmp is a separate, much larger volume, so the NDK is
# installed there and exposed to the SDK as `<sdk>/ndk` -> `<cache>/ndk`.
#
# The script is idempotent: it downloads only when the archive is missing, and
# it re-creates the symlink after a Codespace restart wipes /tmp.
set -euo pipefail

# shellcheck source=common.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/common.sh"

require_cmd curl
require_cmd unzip
require_cmd flutter

# Keep in sync with `val ndkVersion` in the Flutter SDK's FlutterExtension.kt.
readonly NDK_VERSION="28.2.13676358"
readonly NDK_ARCHIVE="android-ndk-r28c-linux.zip"
readonly NDK_ARCHIVE_DIR="android-ndk-r28c"
readonly NDK_URL="https://dl.google.com/android/repository/${NDK_ARCHIVE}"
readonly REQUIRED_FREE_KB=$((4 * 1024 * 1024))

sdk_root="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
if [[ -z "$sdk_root" ]]; then
  die "ANDROID_SDK_ROOT / ANDROID_HOME is not set. See AGENTS.md section 3."
fi

# Fail loudly instead of letting Gradle try (and fail) to provision another version.
flutter_root="$(cd "$(dirname "$(command -v flutter)")/.." && pwd)"
extension_kt="$flutter_root/packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt"
if [[ -f "$extension_kt" ]]; then
  expected="$(sed -n 's/.*val ndkVersion: String = "\([^"]*\)".*/\1/p' "$extension_kt" | head -n 1)"
  if [[ -n "$expected" && "$expected" != "$NDK_VERSION" ]]; then
    die "This Flutter SDK wants NDK $expected, but this script installs $NDK_VERSION. Update scripts/ensure-android-ndk.sh."
  fi
fi

ndk_root="${TMPDIR:-/tmp}/gamiya-android-sdk"
ndk_cache="$ndk_root/ndk"
ndk_home="$ndk_cache/$NDK_VERSION"
sdk_link="$sdk_root/ndk"

if [[ ! -f "$ndk_home/source.properties" ]]; then
  free_kb="$(df -Pk "$ndk_root" 2>/dev/null | awk 'NR==2 {print $4}' || true)"
  if [[ -z "${free_kb:-}" ]]; then
    free_kb="$(df -Pk /tmp | awk 'NR==2 {print $4}')"
  fi
  if [[ -n "${free_kb:-}" && "$free_kb" -lt "$REQUIRED_FREE_KB" ]]; then
    die "Not enough free space for the Android NDK under $ndk_root (need ~4 GB, have $((free_kb / 1024 / 1024)) GB). Set TMPDIR to a larger volume."
  fi

  mkdir -p "$ndk_cache"
  log "Downloading Android NDK $NDK_VERSION (once per Codespace) ..."
  archive="$ndk_root/$NDK_ARCHIVE"
  curl -fL --retry 3 --progress-bar -o "$archive" "$NDK_URL"
  log "Extracting Android NDK $NDK_VERSION ..."
  rm -rf "${ndk_cache:?}/$NDK_ARCHIVE_DIR"
  unzip -q -o "$archive" -d "$ndk_cache"
  rm -f "$archive"
  rm -rf "$ndk_home"
  mv "$ndk_cache/$NDK_ARCHIVE_DIR" "$ndk_home"
fi

if [[ -f "$ndk_home/source.properties" ]]; then
  if [[ -L "$sdk_link" ]]; then
    [[ "$(readlink "$sdk_link")" == "$ndk_cache" ]] || ln -sfn "$ndk_cache" "$sdk_link"
  elif [[ -d "$sdk_link" ]]; then
    if [[ -f "$sdk_link/$NDK_VERSION/source.properties" ]]; then
      ok "Android NDK $NDK_VERSION is installed at $sdk_link"
      exit 0
    fi
    # The Android SDK ships an empty `ndk/` directory; replace it with the link.
    rmdir "$sdk_link" 2>/dev/null || die "$sdk_link is a non-empty directory; remove it manually and re-run."
    ln -s "$ndk_cache" "$sdk_link"
  else
    ln -s "$ndk_cache" "$sdk_link"
  fi
fi

[[ -f "$sdk_link/$NDK_VERSION/source.properties" ]] \
  || die "Android NDK $NDK_VERSION is not usable at $sdk_link/$NDK_VERSION."
ok "Android NDK $NDK_VERSION is available at $sdk_link"
