# iOS Development Toolchain on Linux (`ios-dev`)

Installs Swift, CocoaPods, `pymobiledevice3`, Apple USB udev rules, Linux compatibility shims (`xcrun`, `clang-darwin-cc`, `PlistBuddy`, `patch-omarchy.py`), and an automated `ios-dev-setup` CLI (powered by [`joshuaswarren/omarchy-apple-dev`](https://github.com/joshuaswarren/omarchy-apple-dev)) so you can build, sign, and deploy iOS apps from Linux Dev Containers using your own Xcode `.xip` archive.

## Example Usage

```jsonc
{
  "image": "mcr.microsoft.com/devcontainers/base:dev-ubuntu26.04",
  "features": {
    "ghcr.io/mindelllo/devcontainer-features/ios-dev:1": {
      "swiftVersion": "6.4.0",
      "cocoapodsVersion": "1.17.0",
      "xcodeXipPath": "/opt/xcode/Xcode.xip"
    }
  },
  "mounts": [
    "source=${localEnv:HOME}/Downloads,target=/opt/xcode,type=bind,readonly",
    "source=ios_omarchy_apple_dev,target=/home/vscode/.local/share/omarchy-apple-dev,type=volume",
    "source=ios_xtool_cache,target=/home/vscode/.xtool,type=volume",
    "source=ios_xtool_config,target=/home/vscode/.config/xtool,type=volume",
    "source=ios_swiftpm_cache,target=/home/vscode/.swiftpm,type=volume",
    "source=ios_local_bin,target=/home/vscode/.local/bin,type=volume"
  ],
  "runArgs": [
    "--privileged",
    "-v", "/dev/bus/usb:/dev/bus/usb:rw",
    "-v", "/var/run/usbmuxd:/var/run/usbmuxd"
  ]
}
```

## Options

| Option | Type | Default | Description |
| --- | --- | --- | --- |
| `swiftVersion` | string | `"6.4.0"` | Swift toolchain release version installed from `download.swift.org` into `/opt/swift`. |
| `cocoapodsVersion` | string | `"1.17.0"` | CocoaPods Ruby gem version (`"latest"` for newest gem, `"none"` to skip CocoaPods). |
| `xcodeXipPath` | string | `""` | Optional path inside the container to a user-provided Xcode `.xip` archive. When empty, `ios-dev-setup` auto-detects `Xcode*.xip` in `.devcontainer/bin/`. |
| `autoSetup` | boolean | `true` | Automatically run `ios-dev-setup` during `postCreateCommand` when a `.xip` archive is available, or refresh shims/patches for an existing persistent toolchain. |
| `omarchyRef` | string | `"main"` | Git branch, tag, or commit ref of `joshuaswarren/omarchy-apple-dev` used by `ios-dev-setup`. |
| `installPymobiledevice3` | boolean | `true` | Install `pymobiledevice3` in `/opt/ios-dev/pymobile3-venv` (symlinked at `~/pymobile3-venv`). |
| `configureUsbRules` | boolean | `true` | Configure `/etc/udev/rules.d/52-apple.rules` and `plugdev` group membership for Apple USB devices. |

## Environment Variables

- `SWIFT_HOME=/opt/swift`
- `IOS_DEV_HOME=/opt/ios-dev`
- `IOS_DEV_SHIMS_DIR=/opt/ios-dev/shims`
- `PYMOBILEDEVICE3_VENV=/opt/ios-dev/pymobile3-venv`
- `OMARCHY_APPLE_DEV_DIR` (defaults to `$HOME/.local/share/omarchy-apple-dev` via `/etc/profile.d/ios-dev.sh`)
- `PATH` includes `/opt/ios-dev/bin`, `/opt/swift/usr/bin`, `/opt/ios-dev/pymobile3-venv/bin`, `$HOME/.local/bin`, `$OMARCHY_APPLE_DEV_DIR/cocoapods/bin`, and `$OMARCHY_APPLE_DEV_DIR/linux-bin`.

## Bundled Files

- `/opt/ios-dev/bin/ios-dev` — Generic build & USB deploy CLI for React Native, Expo, and native Xcode projects (auto-detects `ios/`, `.xcworkspace`/`.xcodeproj`, scheme, and `.app` name; writes Metro `ip.txt` for Debug builds).
- `/opt/ios-dev/bin/ios-dev-setup` — Initializes/updates `omarchy-apple-dev`, extracts the iOS SDK from your `.xip`, links shims, applies patches, and runs environment checks.
- `/opt/ios-dev/bin/ios-dev-postcreate` — Non-blocking `postCreateCommand` entrypoint controlled by `autoSetup`.
- `/opt/ios-dev/shims/xcrun`, `clang-darwin-cc`, `PlistBuddy`, `patch-omarchy.py` — Linux compatibility shims and idempotent patches for `omarchy-apple-dev` React Native / CocoaPods builds.

## Notes

See [NOTES.md](NOTES.md) for base image compatibility, persistent volumes, `.xip` provisioning methods, and USB passthrough setup.
