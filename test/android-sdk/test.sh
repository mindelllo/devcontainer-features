#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "ANDROID_HOME is set" bash -c 'test "${ANDROID_HOME}" = "/opt/android"'
check "ANDROID_SDK_ROOT is set" bash -c 'test "${ANDROID_SDK_ROOT}" = "/opt/android"'
check "java is installed" bash -c 'java -version'
check "adb is available" bash -c 'adb version'
check "sdkmanager lists android-36" bash -c 'sdkmanager --list_installed | grep -q "platforms;android-36"'
check "sdkmanager lists build-tools 36.0.0" bash -c 'sdkmanager --list_installed | grep -q "build-tools;36.0.0"'
check "sdkmanager lists ndk 29.0.14206865" bash -c 'sdkmanager --list_installed | grep -q "ndk;29.0.14206865"'
check "ndk current symlink valid" bash -c 'test -d /opt/android/ndk/current'
check "sdkmanager lists cmake 3.30.5" bash -c 'sdkmanager --list_installed | grep -q "cmake;3.30.5"'
check "cmake current symlink valid" bash -c 'test -x /opt/android/cmake/current/bin/cmake'
check "udev rules present" bash -c 'test -f /etc/udev/rules.d/51-android.rules'

reportResults
