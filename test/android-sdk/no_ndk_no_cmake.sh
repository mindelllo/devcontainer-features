#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "adb is available" bash -c 'adb version'
check "platform android-36 installed" bash -c 'sdkmanager --list_installed | grep -q "platforms;android-36"'
check "build-tools 36.0.0 installed" bash -c 'sdkmanager --list_installed | grep -q "build-tools;36.0.0"'
check "ndk not installed" bash -c 'test ! -e /opt/android/ndk'
check "cmake not installed" bash -c 'test ! -e /opt/android/cmake'
check "udev rules skipped" bash -c 'test ! -e /etc/udev/rules.d/51-android.rules'

reportResults
