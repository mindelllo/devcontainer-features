#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "swift 6.4.0 installed" bash -c 'swift --version | grep -q "6.4"'
check "cocoapods 1.17.0 installed" bash -c 'test "$(pod --allow-root --version)" = "1.17.0"'
check "pymobiledevice3 installed" bash -c 'pymobiledevice3 version'
check "Apple USB udev rules present" bash -c 'test -f /etc/udev/rules.d/52-apple.rules'

reportResults
