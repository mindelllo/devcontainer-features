# Android SDK, NDK & Build Tools (android-sdk)

Installs Android Command-Line Tools, `platform-tools` (`adb`), Android SDK platforms, build-tools, optional NDK, CMake, OpenJDK, and ADB USB udev rules.

## Example Usage

```json
"features": {
    "ghcr.io/mindelllo/devcontainer-features/android-sdk:1": {
        "sdkVersion": "11076708",
        "buildVersion": "36",
        "toolsVersion": "36.0.0",
        "ndkVersion": "29.0.14206865",
        "cmakeVersion": "3.30.5",
        "jdkVersion": "17"
    }
}
```

## Options

| Option | Type | Default | Description |
| :--- | :---: | :---: | :--- |
| `sdkVersion` | string | `11076708` | Android command-line tools revision (e.g. `'11076708'`), full zip filename, or `'latest'`. |
| `buildVersion` | string | `36` | Android SDK platform API level(s) to install (comma-separated, e.g. `'36'` or `'35,36'`). |
| `toolsVersion` | string | `36.0.0` | Android build-tools version(s) to install (comma-separated, e.g. `'36.0.0'`). |
| `ndkVersion` | string | `29.0.14206865` | Android NDK version to install, or `'none'` to skip. |
| `cmakeVersion` | string | `3.30.5` | Android SDK CMake version to install, or `'none'` to skip. |
| `jdkVersion` | string | `17` | OpenJDK version to install if Java is not already present, or `'none'` to rely on an existing JDK. |
| `extraPackages` | string | `""` | Optional comma-separated extra `sdkmanager` packages. |
| `configureUsbRules` | boolean | `true` | Install Android ADB udev rules (`51-android.rules`) and add the remote user to `plugdev`. |

> Note: When `publish-features` runs with `generate-docs: true`, this README is automatically refreshed from `devcontainer-feature.json` and `NOTES.md`.
