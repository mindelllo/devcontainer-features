#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "swift 6.3.3 installed" bash -c 'swift --version | grep -q "6.3.3"'
check "cocoapods 1.16.2 installed" bash -c 'test "$(pod --allow-root --version)" = "1.16.2"'
check "configured xcodeXipPath saved" bash -c 'source /opt/ios-dev/config.env && test "${IOS_DEV_DEFAULT_XCODE_XIP_PATH}" = "/opt/xcode/Xcode.xip"'
check "ios-dev-postcreate exits cleanly when xip missing" bash -c 'ios-dev-postcreate'

reportResults
