#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "platform android-35 installed" bash -c 'sdkmanager --list_installed | grep -q "platforms;android-35"'
check "platform android-36 installed" bash -c 'sdkmanager --list_installed | grep -q "platforms;android-36"'
check "build-tools 35.0.0 installed" bash -c 'sdkmanager --list_installed | grep -q "build-tools;35.0.0"'
check "build-tools 36.0.0 installed" bash -c 'sdkmanager --list_installed | grep -q "build-tools;36.0.0"'

reportResults
