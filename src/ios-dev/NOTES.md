## Base Image Compatibility

- **Ubuntu 26.04** (`mcr.microsoft.com/devcontainers/base:dev-ubuntu26.04`): recommended for Swift `6.4.x` and native `libimobiledevice-glue-dev`.
- **Ubuntu 24.04** (`mcr.microsoft.com/devcontainers/base:ubuntu-24.04`): supported for Swift `6.3.x` / `6.4.x` toolchains that publish `ubuntu2404` archives on `download.swift.org`.
- Architectures: `amd64` (`x86_64`) and `arm64` (`aarch64`).

## Providing Your Xcode `.xip` Archive

Dev Container Features run during image build time, before workspace folders or host bind mounts exist. Therefore, `ios-dev` installs the Linux toolchain, shims, and `ios-dev-setup` CLI during build time, and extracts the iOS SDK at runtime from your own `.xip` file using either method:

1. **Auto-detection (`.devcontainer/bin/`):** place your downloaded `Xcode_*.xip` inside `.devcontainer/bin/`. When `autoSetup` is `true` (default), `postCreateCommand` detects and processes it automatically.
2. **Explicit path / bind mount:** mount your host directory containing the `.xip` archive and set `xcodeXipPath`:

```jsonc
"mounts": [
  "source=${localEnv:HOME}/Downloads,target=/opt/xcode,type=bind,readonly"
],
"features": {
  "ghcr.io/mindelllo/devcontainer-features/ios-dev:1": {
    "swiftVersion": "6.4.0",
    "cocoapodsVersion": "1.17.0",
    "xcodeXipPath": "/opt/xcode/Xcode.xip"
  }
}
```

If no `.xip` archive is present during container creation, `ios-dev-postcreate` logs setup instructions and exits `0` without blocking container startup.

## Persistent Volumes

To avoid re-downloading `omarchy-apple-dev` or re-extracting the iOS SDK on every container rebuild, mount persistent Docker volumes for:

- `/home/<user>/.local/share/omarchy-apple-dev`
- `/home/<user>/.xtool`
- `/home/<user>/.config/xtool`
- `/home/<user>/.swiftpm`
- `/home/<user>/.local/bin`

## USB Device Access

To deploy and inspect physical iOS devices over USB from Linux, install and start `usbmuxd` on the host and forward the USB bus and `usbmuxd` socket in `runArgs`:

```jsonc
"runArgs": [
  "--privileged",
  "-v", "/dev/bus/usb:/dev/bus/usb:rw",
  "-v", "/var/run/usbmuxd:/var/run/usbmuxd"
]
```

## `ios-dev-setup` Commands

```bash
ios-dev-setup --xcode-xip /path/to/Xcode.xip  # Extract SDK and initialize toolchain (mode=full by default)
ios-dev-setup --mode no-xcode                 # Override omarchy-apple-dev mode (full or no-xcode)
ios-dev-setup --update                        # Sync omarchy-apple-dev to configured ref
ios-dev-setup --skip-cocoapods                # Skip Linux-shimmed CocoaPods setup
ios-dev-setup --doctor-only                   # Validate installed toolchain and USB status
```

## `ios-dev` Build & Deploy CLI

Run `ios-dev` from your project root (or pass `--ios-dir`) to compile and deploy an iOS app to a USB-connected iPhone:

```bash
ios-dev                                       # Auto-detect ios/, workspace/project, scheme, build Debug & deploy
ios-dev --build-only                          # Compile only (no USB check)
ios-dev --configuration Release --build-only  # Release build
ios-dev --pods                                # Force 'pod install' before building
ios-dev --skip-build                          # Re-deploy existing build output
ios-dev --workspace MyApp.xcworkspace --scheme MyApp --app-name MyApp
```

By default, `ios-dev`:
- Applies bundled Linux shims (`xcrun`, `PlistBuddy`) and `patch-omarchy.py`.
- Runs `pod install` when `Podfile.lock` / `Manifest.lock`, Expo `ExpoModulesProvider.swift`, or React Codegen outputs are missing or stale.
- Updates `ios/.xcode.env.local` (`NODE_BINARY`) and applies Linux compatibility fixes for React Native Pod scripts.
- Writes `ip.txt` into Debug `.app` bundles when `node_modules/react-native` or `REACT_NATIVE_PACKAGER_HOSTNAME` is present.
- Deploys via `device-run.sh` (for `xtool.yml` projects) or `xtool install --usb` / `xtool launch --usb`.
