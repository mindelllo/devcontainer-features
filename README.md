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

## Planned Features

- iOS development toolchain feature (Swift, CocoaPods/Linux shims, and USB tooling)

## Local Testing

### Offline unit tests & linting

```bash
jq . src/android-sdk/devcontainer-feature.json test/android-sdk/scenarios.json >/dev/null
bash -n src/android-sdk/install.sh test/unit_android_sdk.sh test/android-sdk/*.sh
bash test/unit_android_sdk.sh
```

### Integration tests with Dev Container CLI

```bash
npm install -g @devcontainers/cli
devcontainer features test -f android-sdk -i mcr.microsoft.com/devcontainers/base:ubuntu .
```

## License

MIT — see [LICENSE](LICENSE).
