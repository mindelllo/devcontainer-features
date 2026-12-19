#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "swift 6.4.0 installed" bash -c 'swift --version | grep -q "6.4"'
check "cocoapods skipped" bash -c '! command -v pod >/dev/null 2>&1'
check "pymobiledevice3 skipped" bash -c 'test ! -e /opt/ios-dev/pymobile3-venv'
check "Apple USB udev rules skipped" bash -c 'test ! -e /etc/udev/rules.d/52-apple.rules'
check "autoSetup disabled in config" bash -c 'source /opt/ios-dev/config.env && test "${IOS_DEV_DEFAULT_AUTO_SETUP}" = "false"'
check "ios-dev-postcreate reports disabled autoSetup" bash -c 'ios-dev-postcreate | grep -q "autoSetup is disabled"'

reportResults
