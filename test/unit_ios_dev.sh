#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=src/ios-dev/install.sh
source "${REPO_ROOT}/src/ios-dev/install.sh"

# 1. resolve_swift_download_url
test "$(resolve_swift_download_url "6.4.0" "26.04" "amd64")" = "https://download.swift.org/swift-6.4.0-release/ubuntu2604/swift-6.4.0-RELEASE/swift-6.4.0-RELEASE-ubuntu26.04.tar.gz"
test "$(resolve_swift_download_url "6.4.0" "26.04" "arm64")" = "https://download.swift.org/swift-6.4.0-release/ubuntu2604-aarch64/swift-6.4.0-RELEASE/swift-6.4.0-RELEASE-ubuntu26.04-aarch64.tar.gz"
test "$(resolve_swift_download_url "6.3.3" "24.04" "amd64")" = "https://download.swift.org/swift-6.3.3-release/ubuntu2404/swift-6.3.3-RELEASE/swift-6.3.3-RELEASE-ubuntu24.04.tar.gz"
test "$(resolve_swift_download_url "6.3.3" "24.04" "arm64")" = "https://download.swift.org/swift-6.3.3-release/ubuntu2404-aarch64/swift-6.3.3-RELEASE/swift-6.3.3-RELEASE-ubuntu24.04-aarch64.tar.gz"

# 2. detect_target_arch
test "$(detect_target_arch "x86_64")" = "amd64"
test "$(detect_target_arch "amd64")" = "amd64"
test "$(detect_target_arch "aarch64")" = "arm64"
test "$(detect_target_arch "arm64")" = "arm64"
if detect_target_arch "mips64" >/dev/null 2>&1; then
  echo "FAIL: unsupported arch should fail" >&2
  exit 1
fi

# 3. detect_ubuntu_version_id
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cat > "${TMP_DIR}/os-release-2604" <<'EOF'
ID=ubuntu
VERSION_ID="26.04"
EOF
test "$(IOS_DEV_OS_RELEASE_FILE="${TMP_DIR}/os-release-2604" detect_ubuntu_version_id)" = "26.04"

cat > "${TMP_DIR}/os-release-2404" <<'EOF'
ID="ubuntu"
VERSION_ID=24.04
EOF
test "$(IOS_DEV_OS_RELEASE_FILE="${TMP_DIR}/os-release-2404" detect_ubuntu_version_id)" = "24.04"

cat > "${TMP_DIR}/os-release-debian" <<'EOF'
ID=debian
VERSION_ID="12"
EOF
if IOS_DEV_OS_RELEASE_FILE="${TMP_DIR}/os-release-debian" detect_ubuntu_version_id >/dev/null 2>&1; then
  echo "FAIL: non-Ubuntu os-release should fail" >&2
  exit 1
fi

# 4. validate_options
validate_options "6.4.0" "1.17.0" "true" "main" "true" "true"
validate_options "6.3.3" "latest" "false" "v1.2.3" "false" "false"
validate_options "6.2" "none" "true" "0123abcd" "true" "false"

if validate_options "6.4.0-invalid" "1.17.0" "true" "main" "true" "true" >/dev/null 2>&1; then
  echo "FAIL: invalid swiftVersion should fail" >&2
  exit 1
fi
if validate_options "6.4.0" "bad ver" "true" "main" "true" "true" >/dev/null 2>&1; then
  echo "FAIL: invalid cocoapodsVersion should fail" >&2
  exit 1
fi
if validate_options "6.4.0" "1.17.0" "maybe" "main" "true" "true" >/dev/null 2>&1; then
  echo "FAIL: invalid boolean should fail" >&2
  exit 1
fi
if validate_options "6.4.0" "1.17.0" "true" "bad ref" "true" "true" >/dev/null 2>&1; then
  echo "FAIL: omarchyRef with whitespace should fail" >&2
  exit 1
fi

# 5. ios-dev-setup resolve_xcode_xip
# shellcheck source=src/ios-dev/bin/ios-dev-setup
IOS_DEV_CONFIG="${TMP_DIR}/missing.env" source "${REPO_ROOT}/src/ios-dev/bin/ios-dev-setup"

mkdir -p "${TMP_DIR}/ws/.devcontainer/bin"
touch "${TMP_DIR}/ws/.devcontainer/bin/Xcode_27.0.xip"
touch "${TMP_DIR}/ws/.devcontainer/bin/Xcode_27.3.xip"
touch "${TMP_DIR}/ws/.devcontainer/bin/other.xip"

XCODE_XIP=""
IOS_DEV_DEFAULT_XCODE_XIP_PATH=""
test "$(resolve_xcode_xip "${TMP_DIR}/ws")" = "${TMP_DIR}/ws/.devcontainer/bin/Xcode_27.3.xip"

IOS_DEV_DEFAULT_XCODE_XIP_PATH="/opt/xcode/configured.xip"
test "$(resolve_xcode_xip "${TMP_DIR}/ws")" = "/opt/xcode/configured.xip"

XCODE_XIP="/custom/explicit.xip"
test "$(resolve_xcode_xip "${TMP_DIR}/ws")" = "/custom/explicit.xip"

# 6. PlistBuddy shim end-to-end
TEST_PLIST="${TMP_DIR}/Info.plist"
python3 "${REPO_ROOT}/src/ios-dev/shims/PlistBuddy" -c "Add :CFBundleShortVersionString string 1.0.0" "$TEST_PLIST"
python3 "${REPO_ROOT}/src/ios-dev/shims/PlistBuddy" -c "Set :CFBundleShortVersionString 2.3.4" "$TEST_PLIST"
test "$(python3 "${REPO_ROOT}/src/ios-dev/shims/PlistBuddy" -c "Print :CFBundleShortVersionString" "$TEST_PLIST")" = "2.3.4"
python3 "${REPO_ROOT}/src/ios-dev/shims/PlistBuddy" -c "Add :UIRequiredDeviceCapabilities array" "$TEST_PLIST"
python3 "${REPO_ROOT}/src/ios-dev/shims/PlistBuddy" -c "Add :UIRequiredDeviceCapabilities:0 string arm64" "$TEST_PLIST"
test "$(python3 "${REPO_ROOT}/src/ios-dev/shims/PlistBuddy" -c "Print :UIRequiredDeviceCapabilities:0" "$TEST_PLIST")" = "arm64"
python3 "${REPO_ROOT}/src/ios-dev/shims/PlistBuddy" -c "Delete :CFBundleShortVersionString" "$TEST_PLIST"
if python3 "${REPO_ROOT}/src/ios-dev/shims/PlistBuddy" -c "Print :CFBundleShortVersionString" "$TEST_PLIST" >/dev/null 2>&1; then
  echo "FAIL: deleted plist key should not exist" >&2
  exit 1
fi

# 7. patch-omarchy.py idempotency
FAKE_OMARCHY="${TMP_DIR}/omarchy"
mkdir -p "${FAKE_OMARCHY}/cocoapods" "${FAKE_OMARCHY}/tools"
cat > "${FAKE_OMARCHY}/cocoapods/linux.rb" <<'EOF'
      text = File.read(script)
      next unless text.include?('/usr/bin/codesign')
      File.write(script, text.gsub('/usr/bin/codesign', 'codesign'))
    projects = Dir.glob(File.join(dir, '*.xcodeproj')) + Dir.glob(File.join(dir, 'Pods', 'Pods.xcodeproj'))
EOF
cat > "${FAKE_OMARCHY}/tools/xcbuild.py" <<'EOF'
        with open(d["script_path"], "w") as f:
            f.write(d["script"])
EOF

FIRST_OUT="$(python3 "${REPO_ROOT}/src/ios-dev/shims/patch-omarchy.py" "$FAKE_OMARCHY")"
test -n "$FIRST_OUT"
printf '%s\n' "$FIRST_OUT" | grep -q '^\[ios-dev\] Patched '
grep -q 'PlistBuddy' "${FAKE_OMARCHY}/tools/xcbuild.py"
grep -q 'project.pbxproj' "${FAKE_OMARCHY}/cocoapods/linux.rb"

SECOND_OUT="$(python3 "${REPO_ROOT}/src/ios-dev/shims/patch-omarchy.py" "$FAKE_OMARCHY")"
test -z "$SECOND_OUT"

echo "unit_ios_dev.sh OK"
