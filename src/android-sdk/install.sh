#!/usr/bin/env bash
set -euo pipefail

ANDROID_HOME="${ANDROID_HOME:-/opt/android}"
ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME}}"

SDKVERSION="${SDKVERSION:-11076708}"
BUILDVERSION="${BUILDVERSION:-36}"
TOOLSVERSION="${TOOLSVERSION:-36.0.0}"
NDKVERSION="${NDKVERSION:-29.0.14206865}"
CMAKEVERSION="${CMAKEVERSION:-3.30.5}"
JDKVERSION="${JDKVERSION:-17}"
EXTRAPACKAGES="${EXTRAPACKAGES:-}"
CONFIGUREUSBRULES="${CONFIGUREUSBRULES:-true}"

REMOTE_USER="${_REMOTE_USER:-root}"

trim_str() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

resolve_cmdline_tools_archive() {
  local version
  version="$(trim_str "$1")"
  if [[ -z "$version" ]]; then
    echo "Error: sdkVersion cannot be empty." >&2
    return 1
  fi

  if [[ "$version" == "latest" ]]; then
    local xml
    xml="$(curl -fsSL "https://dl.google.com/android/repository/repository2-3.xml")"
    local latest_zip
    latest_zip="$(printf '%s\n' "$xml" | grep -oE 'commandlinetools-linux-[0-9]+_latest\.zip' | sort -V | tail -n1 || true)"
    if [[ -z "$latest_zip" ]]; then
      echo "Error: could not resolve latest Android command-line tools archive from repository2-3.xml." >&2
      return 1
    fi
    printf '%s\n' "$latest_zip"
    return 0
  fi

  if [[ "$version" =~ ^commandlinetools-linux-[0-9]+_latest\.zip$ ]]; then
    printf '%s\n' "$version"
    return 0
  fi

  if [[ "$version" =~ ^[0-9]+$ ]]; then
    printf 'commandlinetools-linux-%s_latest.zip\n' "$version"
    return 0
  fi

  echo "Error: invalid sdkVersion '${version}'. Use a revision number (e.g. '11076708'), 'latest', or full zip filename." >&2
  return 1
}

build_sdkmanager_packages() {
  local build_ver="$1"
  local tools_ver="$2"
  local ndk_ver="$3"
  local cmake_ver="$4"
  local extra_pkgs="$5"

  local packages=("platform-tools")
  local item trimmed

  IFS=',' read -r -a _build_items <<< "$build_ver"
  for item in "${_build_items[@]}"; do
    trimmed="$(trim_str "$item")"
    if [[ -n "$trimmed" ]]; then
      trimmed="${trimmed#android-}"
      packages+=("platforms;android-${trimmed}")
    fi
  done

  IFS=',' read -r -a _tools_items <<< "$tools_ver"
  for item in "${_tools_items[@]}"; do
    trimmed="$(trim_str "$item")"
    if [[ -n "$trimmed" ]]; then
      packages+=("build-tools;${trimmed}")
    fi
  done

  trimmed="$(trim_str "$ndk_ver")"
  if [[ -n "$trimmed" && "$trimmed" != "none" ]]; then
    packages+=("ndk;${trimmed}")
  fi

  trimmed="$(trim_str "$cmake_ver")"
  if [[ -n "$trimmed" && "$trimmed" != "none" ]]; then
    packages+=("cmake;${trimmed}")
  fi

  IFS=',' read -r -a _extra_items <<< "$extra_pkgs"
  for item in "${_extra_items[@]}"; do
    trimmed="$(trim_str "$item")"
    if [[ -n "$trimmed" ]]; then
      packages+=("$trimmed")
    fi
  done

  printf '%s\n' "${packages[@]}"
}

detect_java_home() {
  if [[ -n "${JAVA_HOME:-}" && -x "${JAVA_HOME}/bin/java" ]]; then
    printf '%s\n' "$JAVA_HOME"
    return 0
  fi

  if command -v javac >/dev/null 2>&1; then
    local javac_real
    javac_real="$(readlink -f "$(command -v javac)")"
    printf '%s\n' "$(dirname "$(dirname "$javac_real")")"
    return 0
  fi

  if command -v java >/dev/null 2>&1; then
    local java_real
    java_real="$(readlink -f "$(command -v java)")"
    printf '%s\n' "$(dirname "$(dirname "$java_real")")"
    return 0
  fi

  return 1
}

install_apt_packages() {
  export DEBIAN_FRONTEND=noninteractive
  local apt_pkgs=(ca-certificates curl unzip)

  if [[ "$CONFIGUREUSBRULES" == "true" ]]; then
    apt_pkgs+=(usbutils)
  fi

  local jdk_trimmed
  jdk_trimmed="$(trim_str "$JDKVERSION")"
  if ! command -v java >/dev/null 2>&1 || ! command -v javac >/dev/null 2>&1; then
    if [[ -n "$jdk_trimmed" && "$jdk_trimmed" != "none" ]]; then
      apt_pkgs+=("openjdk-${jdk_trimmed}-jdk-headless")
    fi
  fi

  apt-get update -qq
  apt-get install -qq -y --no-install-recommends "${apt_pkgs[@]}"
  rm -rf /var/lib/apt/lists/*
}

configure_usb_rules() {
  if [[ "$CONFIGUREUSBRULES" != "true" ]]; then
    return 0
  fi

  groupadd -f plugdev
  if [[ "$REMOTE_USER" != "root" ]] && id "$REMOTE_USER" >/dev/null 2>&1; then
    usermod -aG plugdev "$REMOTE_USER"
  fi

  mkdir -p /etc/udev/rules.d
  cat > /etc/udev/rules.d/51-android.rules <<'EOF'
SUBSYSTEM=="usb", ATTR{idVendor}=="04e8", MODE="0666", GROUP="plugdev"
SUBSYSTEM=="usb", ATTR{idVendor}=="18d1", MODE="0666", GROUP="plugdev"
SUBSYSTEM=="usb", ATTR{idVendor}=="0bb4", MODE="0666", GROUP="plugdev"
SUBSYSTEM=="usb", ATTR{idVendor}=="22b8", MODE="0666", GROUP="plugdev"
SUBSYSTEM=="usb", ATTR{idVendor}=="1004", MODE="0666", GROUP="plugdev"
EOF
  chmod 644 /etc/udev/rules.d/51-android.rules
}

write_profile_script() {
  local java_home_val="$1"
  local ndk_trimmed="$2"
  local cmake_trimmed="$3"

  {
    echo "export ANDROID_HOME=${ANDROID_HOME}"
    echo "export ANDROID_SDK_ROOT=${ANDROID_SDK_ROOT}"
    echo "export ADB_INSTALL_TIMEOUT=10"
    if [[ -n "$java_home_val" ]]; then
      echo "export JAVA_HOME=\"\${JAVA_HOME:-${java_home_val}}\""
    fi
    if [[ -n "$ndk_trimmed" && "$ndk_trimmed" != "none" ]]; then
      echo "export ANDROID_NDK_HOME=${ANDROID_HOME}/ndk/current"
    fi
    if [[ -n "$cmake_trimmed" && "$cmake_trimmed" != "none" ]]; then
      echo "export CMAKE_BIN_PATH=${ANDROID_HOME}/cmake/current/bin"
    fi
    echo 'export PATH="${CMAKE_BIN_PATH:+${CMAKE_BIN_PATH}:}${ANDROID_HOME}/cmdline-tools/latest/bin:${ANDROID_HOME}/platform-tools:${ANDROID_HOME}/emulator:${PATH}"'
  } > /etc/profile.d/android-sdk.sh
  chmod 644 /etc/profile.d/android-sdk.sh
}

main() {
  if [[ "$(id -u)" -ne 0 ]]; then
    echo "Error: android-sdk feature install.sh must run as root." >&2
    exit 1
  fi

  install_apt_packages

  local resolved_java_home=""
  if resolved_java_home="$(detect_java_home)"; then
    export JAVA_HOME="$resolved_java_home"
    echo "Using JAVA_HOME=${JAVA_HOME}"
  else
    echo "Error: Java (java/javac) is not installed and jdkVersion='${JDKVERSION}'. Install Java first or set jdkVersion (e.g. '17' or '21')." >&2
    exit 1
  fi

  local archive_name
  archive_name="$(resolve_cmdline_tools_archive "$SDKVERSION")"
  local download_url="https://dl.google.com/android/repository/${archive_name}"
  echo "Downloading Android command-line tools: ${download_url}"

  local tmp_dir
  tmp_dir="$(mktemp -d)"
  trap 'rm -rf "$tmp_dir"' EXIT

  curl -fsSL "$download_url" -o "${tmp_dir}/sdk.zip"
  mkdir -p "${ANDROID_HOME}/cmdline-tools"
  unzip -q -d "${tmp_dir}/unpacked" "${tmp_dir}/sdk.zip"
  rm -rf "${ANDROID_HOME}/cmdline-tools/latest"
  mv "${tmp_dir}/unpacked/cmdline-tools" "${ANDROID_HOME}/cmdline-tools/latest"
  rm -rf "$tmp_dir"
  trap - EXIT

  export PATH="${ANDROID_HOME}/cmdline-tools/latest/bin:${ANDROID_HOME}/platform-tools:${PATH}"
  local sdkmanager_bin="${ANDROID_HOME}/cmdline-tools/latest/bin/sdkmanager"

  # Accept SDK licenses without tripping pipefail on SIGPIPE from `yes`.
  set +o pipefail
  yes | "$sdkmanager_bin" --sdk_root="$ANDROID_HOME" --licenses >/dev/null
  set -o pipefail

  local packages=()
  while IFS= read -r pkg; do
    [[ -n "$pkg" ]] && packages+=("$pkg")
  done < <(build_sdkmanager_packages "$BUILDVERSION" "$TOOLSVERSION" "$NDKVERSION" "$CMAKEVERSION" "$EXTRAPACKAGES")

  echo "Installing Android SDK packages: ${packages[*]}"
  "$sdkmanager_bin" --sdk_root="$ANDROID_HOME" "${packages[@]}"

  local ndk_trimmed cmake_trimmed
  ndk_trimmed="$(trim_str "$NDKVERSION")"
  cmake_trimmed="$(trim_str "$CMAKEVERSION")"

  if [[ -n "$ndk_trimmed" && "$ndk_trimmed" != "none" && -d "${ANDROID_HOME}/ndk/${ndk_trimmed}" ]]; then
    ln -sfn "${ANDROID_HOME}/ndk/${ndk_trimmed}" "${ANDROID_HOME}/ndk/current"
  fi
  if [[ -n "$cmake_trimmed" && "$cmake_trimmed" != "none" && -d "${ANDROID_HOME}/cmake/${cmake_trimmed}" ]]; then
    ln -sfn "${ANDROID_HOME}/cmake/${cmake_trimmed}" "${ANDROID_HOME}/cmake/current"
  fi

  rm -rf "${ANDROID_HOME}/.android"

  # Shared writable permissions via dedicated 'android' group (no world-writable 777).
  groupadd -f android
  if [[ "$REMOTE_USER" != "root" ]] && id "$REMOTE_USER" >/dev/null 2>&1; then
    usermod -aG android "$REMOTE_USER"
  fi
  chgrp -R android "$ANDROID_HOME"
  chmod -R g+rwX "$ANDROID_HOME"
  find "$ANDROID_HOME" -type d -exec chmod g+s {} +

  configure_usb_rules
  write_profile_script "$resolved_java_home" "$ndk_trimmed" "$cmake_trimmed"

  echo "Android SDK feature installation complete (${ANDROID_HOME})."
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
