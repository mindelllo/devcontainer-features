#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "adb is available" bash -c 'adb version'
check "platform android-35 installed" bash -c 'sdkmanager --list_installed | grep -q "platforms;android-35"'
check "build-tools 35.0.0 installed" bash -c 'sdkmanager --list_installed | grep -q "build-tools;35.0.0"'
check "ndk 27.1.12297006 installed" bash -c 'sdkmanager --list_installed | grep -q "ndk;27.1.12297006"'
check "ndk current points to 27.1.12297006" bash -c 'test "$(readlink -f /opt/android/ndk/current)" = "/opt/android/ndk/27.1.12297006"'
check "cmake 3.22.1 installed" bash -c 'sdkmanager --list_installed | grep -q "cmake;3.22.1"'
check "cmake current points to 3.22.1" bash -c 'test "$(readlink -f /opt/android/cmake/current)" = "/opt/android/cmake/3.22.1"'

reportResults
