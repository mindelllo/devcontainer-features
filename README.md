# Dev Container Features

Open-source collection of [Dev Container Features](https://containers.dev/implementors/features/) maintained by [`mindelllo`](https://github.com/mindelllo), focused on mobile and cross-platform development (React Native, Expo, Flutter, and native SDKs).

## Available Features

### [`android-sdk`](src/android-sdk)

Installs Android Command-Line Tools, `platform-tools` (`adb`), Android SDK platforms, build-tools, optional NDK, CMake, OpenJDK, and ADB USB udev rules — all configurable by version.

```jsonc
{
  "image": "mcr.microsoft.com/devcontainers/base:ubuntu",
  "features": {
    "ghcr.io/mindelllo/devcontainer-features/android-sdk:1": {
      "sdkVersion": "11076708",
      "buildVersion": "36",
      "toolsVersion": "36.0.0",
      "ndkVersion": "29.0.14206865",
      "cmakeVersion": "3.30.5",
      "jdkVersion": "17",
      "configureUsbRules": true
    }
  },
  "runArgs": [
    "--privileged",
    "-v", "/dev/bus/usb:/dev/bus/usb:rw"
  ]
}
```

See [src/android-sdk/README.md](src/android-sdk/README.md) for all options and notes.

### [`ios-dev`](src/ios-dev)

Installs Swift, CocoaPods, `pymobiledevice3`, Apple USB udev rules, Linux compatibility shims, and the `ios-dev-setup` CLI (powered by `omarchy-apple-dev`) so you can build iOS apps on Linux using your own Xcode `.xip` archive.

```jsonc
{
  "image": "mcr.microsoft.com/devcontainers/base:dev-ubuntu26.04",
  "features": {
    "ghcr.io/mindelllo/devcontainer-features/android-sdk:1": {
      "buildVersion": "36",
      "toolsVersion": "36.0.0",
      "ndkVersion": "29.0.14206865"
    },
    "ghcr.io/mindelllo/devcontainer-features/ios-dev:1": {
      "swiftVersion": "6.4.0",
      "cocoapodsVersion": "1.17.0",
      "xcodeXipPath": "/opt/xcode/Xcode.xip"
    }
  },
  "mounts": [
    "source=${localEnv:HOME}/Downloads,target=/opt/xcode,type=bind,readonly"
  ],
  "runArgs": [
    "--privileged",
    "-v", "/dev/bus/usb:/dev/bus/usb:rw",
    "-v", "/var/run/usbmuxd:/var/run/usbmuxd"
  ]
}
```

See [src/ios-dev/README.md](src/ios-dev/README.md) for all options, persistent volumes, and `.xip` setup details.

## Local Testing

### Offline unit tests & linting

```bash
jq . src/android-sdk/devcontainer-feature.json test/android-sdk/scenarios.json src/ios-dev/devcontainer-feature.json test/ios-dev/scenarios.json >/dev/null
bash -n src/android-sdk/install.sh test/unit_android_sdk.sh test/android-sdk/*.sh src/ios-dev/install.sh src/ios-dev/bin/* src/ios-dev/shims/xcrun src/ios-dev/shims/clang-darwin-cc test/unit_ios_dev.sh test/ios-dev/*.sh
python3 -c 'import ast; [ast.parse(open(p).read(), p) for p in ["src/ios-dev/shims/PlistBuddy", "src/ios-dev/shims/patch-omarchy.py"]]'
bash test/unit_android_sdk.sh
bash test/unit_ios_dev.sh
```

### Integration tests with Dev Container CLI

```bash
npm install -g @devcontainers/cli
devcontainer features test -f android-sdk -i mcr.microsoft.com/devcontainers/base:ubuntu .
devcontainer features test -f ios-dev -i mcr.microsoft.com/devcontainers/base:dev-ubuntu26.04 .
```

## License

MIT — see [LICENSE](LICENSE).
