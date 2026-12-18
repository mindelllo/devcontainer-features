## Usage Notes

### USB Debugging (ADB) on Linux Hosts

Dev Container Features cannot mount host devices directly. To connect a physical Android device over USB, add the following to your `devcontainer.json`:

```jsonc
"runArgs": [
  "--privileged",
  "-v", "/dev/bus/usb:/dev/bus/usb:rw"
]
```

If you store persistent ADB keys in your workspace or host, set `ADB_VENDOR_KEYS` in `containerEnv` (for example, `"/workspaces/my-app/.android"`).

### Composing with the Java Feature

If you already install a JDK with `ghcr.io/devcontainers/features/java:1`, set `"jdkVersion": "none"` (or keep the default — `install.sh` automatically reuses an existing `java`/`javac` on `PATH`).

### Stable Symlinks

When installed, this feature maintains stable symlinks:
- `/opt/android/ndk/current` → `/opt/android/ndk/<ndkVersion>` (exposed as `ANDROID_NDK_HOME`)
- `/opt/android/cmake/current` → `/opt/android/cmake/<cmakeVersion>` (added to `PATH`)
