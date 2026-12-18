#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=src/android-sdk/install.sh
source "${REPO_ROOT}/src/android-sdk/install.sh"

# 1. resolve_cmdline_tools_archive
test "$(resolve_cmdline_tools_archive "11076708")" = "commandlinetools-linux-11076708_latest.zip"
test "$(resolve_cmdline_tools_archive "  13114758  ")" = "commandlinetools-linux-13114758_latest.zip"
test "$(resolve_cmdline_tools_archive "commandlinetools-linux-99999_latest.zip")" = "commandlinetools-linux-99999_latest.zip"

if resolve_cmdline_tools_archive "invalid-ver" >/dev/null 2>&1; then
  echo "FAIL: invalid sdkVersion should fail" >&2
  exit 1
fi
if resolve_cmdline_tools_archive "" >/dev/null 2>&1; then
  echo "FAIL: empty sdkVersion should fail" >&2
  exit 1
fi

# 2. build_sdkmanager_packages: default single values
mapfile -t pkgs_default < <(build_sdkmanager_packages "36" "36.0.0" "29.0.14206865" "3.30.5" "")
test "${pkgs_default[*]}" = "platform-tools platforms;android-36 build-tools;36.0.0 ndk;29.0.14206865 cmake;3.30.5"

# 3. build_sdkmanager_packages: multiple platforms & build-tools, android- prefix, extras, no NDK/CMake
mapfile -t pkgs_multi < <(build_sdkmanager_packages "android-35, 36" "35.0.0, 36.0.0" "none" "none" "extras;google;m2repository")
test "${pkgs_multi[*]}" = "platform-tools platforms;android-35 platforms;android-36 build-tools;35.0.0 build-tools;36.0.0 extras;google;m2repository"

echo "unit_android_sdk.sh OK"
