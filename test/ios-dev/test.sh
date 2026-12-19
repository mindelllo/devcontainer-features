#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "SWIFT_HOME is set" bash -c 'test "${SWIFT_HOME}" = "/opt/swift"'
check "IOS_DEV_HOME is set" bash -c 'test "${IOS_DEV_HOME}" = "/opt/ios-dev"'
check "swift is installed" bash -c 'swift --version'
check "cocoapods is installed" bash -c 'pod --allow-root --version'
check "pymobiledevice3 is installed" bash -c 'pymobiledevice3 version'
check "ios-dev CLI works" bash -c 'ios-dev --help | grep -q -- "--build-only"'
check "ios-dev-setup CLI works" bash -c 'ios-dev-setup --help | grep -q -- "--xcode-xip"'
check "ios-dev-postcreate exits cleanly without xip" bash -c 'ios-dev-postcreate'
check "bundled shims are executable" bash -c 'test -x /opt/ios-dev/shims/xcrun && test -x /opt/ios-dev/shims/clang-darwin-cc && test -x /opt/ios-dev/shims/PlistBuddy && test -x /opt/ios-dev/shims/patch-omarchy.py'
check "config.env is created" bash -c 'test -f /opt/ios-dev/config.env'
check "Apple USB udev rules present" bash -c 'test -f /etc/udev/rules.d/52-apple.rules && grep -q "05ac" /etc/udev/rules.d/52-apple.rules'

reportResults
