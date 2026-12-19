#!/usr/bin/env bash
set -euo pipefail

FEATURE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

SWIFT_HOME="${SWIFT_HOME:-/opt/swift}"
IOS_DEV_HOME="${IOS_DEV_HOME:-/opt/ios-dev}"
IOS_DEV_SHIMS_DIR="${IOS_DEV_HOME}/shims"
IOS_DEV_BIN_DIR="${IOS_DEV_HOME}/bin"
PYMOBILEDEVICE3_VENV="${IOS_DEV_HOME}/pymobile3-venv"

SWIFT_VERSION="${SWIFTVERSION:-6.4.0}"
COCOAPODS_VERSION="${COCOAPODSVERSION:-1.17.0}"
XCODE_XIP_PATH="${XCODEXIPPATH:-}"
AUTO_SETUP="${AUTOSETUP:-true}"
OMARCHY_REF="${OMARCHYREF:-main}"
INSTALL_PYMOBILEDEVICE3="${INSTALLPYMOBILEDEVICE3:-true}"
CONFIGURE_USB_RULES="${CONFIGUREUSBRULES:-true}"

trim_str() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

validate_options() {
  local swift_ver cocoapods_ver auto_setup omarchy_ref install_pmd3 configure_usb
  swift_ver="$(trim_str "${1:-$SWIFT_VERSION}")"
  cocoapods_ver="$(trim_str "${2:-$COCOAPODS_VERSION}")"
  auto_setup="$(trim_str "${3:-$AUTO_SETUP}")"
  omarchy_ref="$(trim_str "${4:-$OMARCHY_REF}")"
  install_pmd3="$(trim_str "${5:-$INSTALL_PYMOBILEDEVICE3}")"
  configure_usb="$(trim_str "${6:-$CONFIGURE_USB_RULES}")"

  if [[ ! "$swift_ver" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]]; then
    echo "Error: invalid swiftVersion '${swift_ver}'. Expected format like '6.4.0' or '6.3.3'." >&2
    return 1
  fi

  if [[ "$cocoapods_ver" != "none" && "$cocoapods_ver" != "latest" ]] \
    && [[ ! "$cocoapods_ver" =~ ^[0-9]+\.[0-9]+(\.[0-9]+([.-][0-9A-Za-z.]+)?)?$ ]]; then
    echo "Error: invalid cocoapodsVersion '${cocoapods_ver}'. Expected a version like '1.17.0', 'latest', or 'none'." >&2
    return 1
  fi

  local bool_val
  for bool_val in "$auto_setup" "$install_pmd3" "$configure_usb"; do
    if [[ "$bool_val" != "true" && "$bool_val" != "false" ]]; then
      echo "Error: boolean option must be 'true' or 'false', got '${bool_val}'." >&2
      return 1
    fi
  done

  if [[ -z "$omarchy_ref" || "$omarchy_ref" =~ [[:space:]] ]]; then
    echo "Error: invalid omarchyRef '${omarchy_ref}'. Must be non-empty without whitespace." >&2
    return 1
  fi
}

detect_target_arch() {
  local raw="${1:-}"
  if [[ -z "$raw" ]]; then
    if command -v dpkg >/dev/null 2>&1; then
      raw="$(dpkg --print-architecture)"
    else
      raw="$(uname -m)"
    fi
  fi

  case "$raw" in
    amd64|x86_64) printf 'amd64\n' ;;
    arm64|aarch64) printf 'arm64\n' ;;
    *)
      echo "Error: unsupported architecture '${raw}'. Supported: amd64, arm64." >&2
      return 1
      ;;
  esac
}

detect_ubuntu_version_id() {
  local os_release_file="${IOS_DEV_OS_RELEASE_FILE:-/etc/os-release}"
  if [[ ! -f "$os_release_file" ]]; then
    echo "Error: '${os_release_file}' not found; cannot detect Ubuntu version." >&2
    return 1
  fi

  local distro_id="" version_id=""
  distro_id="$(awk -F= '/^ID=/{gsub(/"/,"",$2); print tolower($2); exit}' "$os_release_file")"
  version_id="$(awk -F= '/^VERSION_ID=/{gsub(/"/,"",$2); print $2; exit}' "$os_release_file")"

  if [[ "$distro_id" != "ubuntu" ]]; then
    echo "Error: unsupported distribution '${distro_id:-unknown}'. The ios-dev feature requires Ubuntu (e.g. 24.04 or 26.04)." >&2
    return 1
  fi

  if [[ -z "$version_id" ]]; then
    echo "Error: VERSION_ID not found in '${os_release_file}'." >&2
    return 1
  fi

  printf '%s\n' "$version_id"
}

resolve_swift_download_url() {
  local swift_ver="$1"
  local ubuntu_ver="$2"
  local arch="$3"

  local ubuntu_dot="ubuntu${ubuntu_ver}"
  local ubuntu_compact="ubuntu${ubuntu_ver//./}"
  local platform archive

  if [[ "$arch" == "arm64" ]]; then
    platform="${ubuntu_compact}-aarch64"
    archive="swift-${swift_ver}-RELEASE-${ubuntu_dot}-aarch64.tar.gz"
  elif [[ "$arch" == "amd64" ]]; then
    platform="${ubuntu_compact}"
    archive="swift-${swift_ver}-RELEASE-${ubuntu_dot}.tar.gz"
  else
    echo "Error: unsupported arch '${arch}'." >&2
    return 1
  fi

  printf 'https://download.swift.org/swift-%s-release/%s/swift-%s-RELEASE/%s\n' \
    "$swift_ver" "$platform" "$swift_ver" "$archive"
}

resolve_remote_user() {
  local user="${_REMOTE_USER:-root}"
  if [[ "$user" == "root" ]] && id vscode >/dev/null 2>&1; then
    # Respect explicit _REMOTE_USER=root when Dev Container CLI passes it; only fallback if unset.
    if [[ -z "${_REMOTE_USER:-}" ]]; then
      user="vscode"
    fi
  fi
  printf '%s\n' "$user"
}

resolve_remote_user_home() {
  local user="$1"
  if [[ -n "${_REMOTE_USER_HOME:-}" ]]; then
    printf '%s\n' "$_REMOTE_USER_HOME"
    return 0
  fi
  local home_dir=""
  home_dir="$(getent passwd "$user" | cut -d: -f6 || true)"
  if [[ -z "$home_dir" ]]; then
    if [[ "$user" == "root" ]]; then
      home_dir="/root"
    else
      home_dir="/home/${user}"
    fi
  fi
  printf '%s\n' "$home_dir"
}

install_apt_dependencies() {
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq

  local apt_pkgs=(
    binutils
    build-essential
    ca-certificates
    cmake
    curl
    file
    git
    gnupg2
    jq
    libc6-dev
    libcurl4-openssl-dev
    libedit2
    libffi-dev
    libfuse3-dev
    libbz2-dev
    libheif-dev
    libheif-examples
    libicu-dev
    libimobiledevice-dev
    libimobiledevice-utils
    liblzma-dev
    libncurses-dev
    libpython3-dev
    libsqlite3-0
    libssl-dev
    libusbmuxd-dev
    libxml2-dev
    libyaml-dev
    libz3-dev
    llvm
    ninja-build
    pkg-config
    poppler-utils
    python3
    python3-venv
    rsync
    tzdata
    unzip
    usbmuxd
    usbutils
    zip
    zlib1g-dev
  )

  if [[ "$COCOAPODS_VERSION" != "none" ]]; then
    apt_pkgs+=(ruby-full)
  fi

  local opt_pkg
  for opt_pkg in libimobiledevice-glue-dev libncurses6 libncursesw6 libtinfo6; do
    if apt-cache show "$opt_pkg" >/dev/null 2>&1; then
      apt_pkgs+=("$opt_pkg")
    fi
  done

  # Pick the newest available versioned GCC/libstdc++ dev headers for Swift on Ubuntu 24.04/26.04.
  local gcc_ver
  for gcc_ver in 15 14 13; do
    if apt-cache show "libgcc-${gcc_ver}-dev" >/dev/null 2>&1 && apt-cache show "libstdc++-${gcc_ver}-dev" >/dev/null 2>&1; then
      apt_pkgs+=("libgcc-${gcc_ver}-dev" "libstdc++-${gcc_ver}-dev")
      break
    fi
  done

  apt-get install -qq -y --no-install-recommends "${apt_pkgs[@]}"
  rm -rf /var/lib/apt/lists/*
}

install_swift() {
  local remote_user="$1"
  local ubuntu_ver arch swift_url
  ubuntu_ver="$(detect_ubuntu_version_id)"
  arch="$(detect_target_arch)"
  swift_url="$(resolve_swift_download_url "$SWIFT_VERSION" "$ubuntu_ver" "$arch")"

  echo "Downloading Swift ${SWIFT_VERSION} for Ubuntu ${ubuntu_ver} (${arch}): ${swift_url}"
  local tmp_tar
  tmp_tar="$(mktemp /tmp/swift.XXXXXX.tar.gz)"
  trap 'rm -f "$tmp_tar"' RETURN

  if ! curl -fsSL "$swift_url" -o "$tmp_tar"; then
    echo "Error: failed to download Swift toolchain from ${swift_url}." >&2
    echo "Verify that Swift ${SWIFT_VERSION} publishes official binaries for Ubuntu ${ubuntu_ver} (${arch})." >&2
    return 1
  fi

  rm -rf "$SWIFT_HOME"
  mkdir -p "$SWIFT_HOME"
  tar -xzf "$tmp_tar" --strip-components=1 -C "$SWIFT_HOME"
  rm -f "$tmp_tar"
  trap - RETURN

  "${SWIFT_HOME}/usr/bin/swift" --version
  if [[ -d "${SWIFT_HOME}/usr/share/pm" ]] && id "$remote_user" >/dev/null 2>&1; then
    chown -R "${remote_user}:$(id -gn "$remote_user")" "${SWIFT_HOME}/usr/share/pm"
  fi
}

install_cocoapods() {
  if [[ "$COCOAPODS_VERSION" == "none" ]]; then
    echo "Skipping CocoaPods installation (cocoapodsVersion=none)."
    return 0
  fi

  if [[ "$COCOAPODS_VERSION" == "latest" ]]; then
    echo "Installing latest CocoaPods gem..."
    gem install --no-document cocoapods
  else
    echo "Installing CocoaPods ${COCOAPODS_VERSION}..."
    gem install --no-document cocoapods -v "$COCOAPODS_VERSION"
  fi

  pod --allow-root --version
}

install_pymobiledevice3() {
  local remote_user="$1"
  local remote_home="$2"

  if [[ "$INSTALL_PYMOBILEDEVICE3" != "true" ]]; then
    echo "Skipping pymobiledevice3 installation (installPymobiledevice3=false)."
    return 0
  fi

  local python_real
  python_real="$(python3 -c 'import os,sys; print(os.path.realpath(sys.executable))')"
  echo "Installing pymobiledevice3 into ${PYMOBILEDEVICE3_VENV} using ${python_real}..."
  mkdir -p "$IOS_DEV_HOME"
  "$python_real" -m venv "$PYMOBILEDEVICE3_VENV"
  "${PYMOBILEDEVICE3_VENV}/bin/pip" install --no-cache-dir pymobiledevice3
  "${PYMOBILEDEVICE3_VENV}/bin/python" -c 'import cryptography, pymobiledevice3'
  test -x "${PYMOBILEDEVICE3_VENV}/bin/pymobiledevice3"
  "${PYMOBILEDEVICE3_VENV}/bin/pip" show pymobiledevice3 | sed -n 's/^Version: /pymobiledevice3 /p'

  if id "$remote_user" >/dev/null 2>&1; then
    chown -R "${remote_user}:$(id -gn "$remote_user")" "$PYMOBILEDEVICE3_VENV"
  fi

  # Symlink ~/pymobile3-venv for compatibility with upstream omarchy-apple-dev scripts.
  if [[ -n "$remote_home" && ! -e "${remote_home}/pymobile3-venv" ]]; then
    mkdir -p "$remote_home"
    ln -s "$PYMOBILEDEVICE3_VENV" "${remote_home}/pymobile3-venv"
    if id "$remote_user" >/dev/null 2>&1; then
      chown -h "${remote_user}:$(id -gn "$remote_user")" "${remote_home}/pymobile3-venv"
    fi
  fi
}

install_feature_assets() {
  mkdir -p "$IOS_DEV_SHIMS_DIR" "$IOS_DEV_BIN_DIR"
  cp -a "${FEATURE_DIR}/shims/." "$IOS_DEV_SHIMS_DIR/"
  cp -a "${FEATURE_DIR}/bin/." "$IOS_DEV_BIN_DIR/"
  chmod 0755 "${IOS_DEV_SHIMS_DIR}"/* "${IOS_DEV_BIN_DIR}"/*

  {
    printf 'IOS_DEV_DEFAULT_SWIFT_VERSION=%q\n' "$SWIFT_VERSION"
    printf 'IOS_DEV_DEFAULT_COCOAPODS_VERSION=%q\n' "$COCOAPODS_VERSION"
    printf 'IOS_DEV_DEFAULT_XCODE_XIP_PATH=%q\n' "$XCODE_XIP_PATH"
    printf 'IOS_DEV_DEFAULT_AUTO_SETUP=%q\n' "$AUTO_SETUP"
    printf 'IOS_DEV_DEFAULT_OMARCHY_REF=%q\n' "$OMARCHY_REF"
    printf 'IOS_DEV_DEFAULT_INSTALL_PYMOBILEDEVICE3=%q\n' "$INSTALL_PYMOBILEDEVICE3"
  } > "${IOS_DEV_HOME}/config.env"
  chmod 0644 "${IOS_DEV_HOME}/config.env"
}

configure_usb_rules() {
  local remote_user="$1"
  if [[ "$CONFIGURE_USB_RULES" != "true" ]]; then
    echo "Skipping Apple USB udev rules (configureUsbRules=false)."
    return 0
  fi

  groupadd -f plugdev
  if [[ "$remote_user" != "root" ]] && id "$remote_user" >/dev/null 2>&1; then
    usermod -aG plugdev "$remote_user"
  fi

  mkdir -p /etc/udev/rules.d
  echo 'SUBSYSTEM=="usb", ATTR{idVendor}=="05ac", MODE="0666", GROUP="plugdev"' > /etc/udev/rules.d/52-apple.rules
  chmod 0644 /etc/udev/rules.d/52-apple.rules
}

configure_user_environment() {
  local remote_user="$1"
  local remote_home="$2"

  mkdir -p \
    "${remote_home}/.local/bin" \
    "${remote_home}/.local/share/omarchy-apple-dev" \
    "${remote_home}/.xtool" \
    "${remote_home}/.config/xtool" \
    "${remote_home}/.swiftpm"

  if id "$remote_user" >/dev/null 2>&1; then
    chown -R "${remote_user}:$(id -gn "$remote_user")" \
      "${remote_home}/.local" \
      "${remote_home}/.xtool" \
      "${remote_home}/.config" \
      "${remote_home}/.swiftpm"
  fi

  cat > /etc/profile.d/ios-dev.sh <<EOF
export SWIFT_HOME="${SWIFT_HOME}"
export IOS_DEV_HOME="${IOS_DEV_HOME}"
export IOS_DEV_SHIMS_DIR="${IOS_DEV_SHIMS_DIR}"
export PYMOBILEDEVICE3_VENV="${PYMOBILEDEVICE3_VENV}"
export OMARCHY_APPLE_DEV_DIR="\${OMARCHY_APPLE_DEV_DIR:-\$HOME/.local/share/omarchy-apple-dev}"
for _ios_dev_dir in \\
  "${IOS_DEV_BIN_DIR}" \\
  "${SWIFT_HOME}/usr/bin" \\
  "\${OMARCHY_APPLE_DEV_DIR}/cocoapods/bin" \\
  "\$HOME/.local/bin" \\
  "${PYMOBILEDEVICE3_VENV}/bin" \\
  "\${OMARCHY_APPLE_DEV_DIR}/linux-bin"; do
  if [ -d "\$_ios_dev_dir" ] || [ "\$_ios_dev_dir" = "\${OMARCHY_APPLE_DEV_DIR}/cocoapods/bin" ] || [ "\$_ios_dev_dir" = "\${OMARCHY_APPLE_DEV_DIR}/linux-bin" ]; then
    case ":\${PATH}:" in
      *":\${_ios_dev_dir}:"*) ;;
      *) export PATH="\${_ios_dev_dir}:\${PATH}" ;;
    esac
  fi
done
unset _ios_dev_dir
EOF
  chmod 0644 /etc/profile.d/ios-dev.sh

  local marker="# ios-dev feature environment"
  if [[ -f /etc/bash.bashrc ]] && ! grep -qF "$marker" /etc/bash.bashrc; then
    cat >> /etc/bash.bashrc <<EOF

${marker}
if [ -r /etc/profile.d/ios-dev.sh ]; then
  . /etc/profile.d/ios-dev.sh
fi
EOF
  fi
}

main() {
  if [[ "$(id -u)" -ne 0 ]]; then
    echo "Error: ios-dev feature install.sh must run as root." >&2
    exit 1
  fi

  SWIFT_VERSION="$(trim_str "$SWIFT_VERSION")"
  COCOAPODS_VERSION="$(trim_str "$COCOAPODS_VERSION")"
  XCODE_XIP_PATH="$(trim_str "$XCODE_XIP_PATH")"
  AUTO_SETUP="$(trim_str "$AUTO_SETUP")"
  OMARCHY_REF="$(trim_str "$OMARCHY_REF")"
  INSTALL_PYMOBILEDEVICE3="$(trim_str "$INSTALL_PYMOBILEDEVICE3")"
  CONFIGURE_USB_RULES="$(trim_str "$CONFIGURE_USB_RULES")"

  validate_options \
    "$SWIFT_VERSION" \
    "$COCOAPODS_VERSION" \
    "$AUTO_SETUP" \
    "$OMARCHY_REF" \
    "$INSTALL_PYMOBILEDEVICE3" \
    "$CONFIGURE_USB_RULES"

  local remote_user remote_home
  remote_user="$(resolve_remote_user)"
  remote_home="$(resolve_remote_user_home "$remote_user")"
  echo "Installing ios-dev feature for remote user '${remote_user}' (home: ${remote_home})..."

  install_apt_dependencies
  install_swift "$remote_user"
  install_cocoapods
  install_pymobiledevice3 "$remote_user" "$remote_home"
  install_feature_assets
  configure_usb_rules "$remote_user"
  configure_user_environment "$remote_user" "$remote_home"

  echo "iOS development feature installation complete."
  echo "Run 'ios-dev-setup --xcode-xip <path>' (or place Xcode*.xip in .devcontainer/bin/) to extract the iOS SDK."
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
