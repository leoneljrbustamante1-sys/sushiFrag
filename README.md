# TeaHack TempRoot Manager 1.1

A Flutter application targeting Android, Windows, Linux, and macOS.

## Root access behavior

On Android, **REQUEST EXISTING ROOT ACCESS** calls `su -c id` through a native Kotlin bridge. If a supported
superuser manager is already installed and configured, it may display its
authorization prompt and grant this app the requested identity check. The app
does not install a superuser binary, exploit a vulnerability, bypass a locked
bootloader, patch boot images, or defeat verified boot.

On Windows, Linux, and macOS, the app acts as an ADB companion for an Android
device. It can check ADB, scan authorized devices, request an `su -c id`
identity check on the connected device, inspect Android properties, detect
common root-manager package names, and request a normal reboot.

A successful `su -c id` check proves that the current request was authorized;
it does not promise persistent or time-limited root. The installed root manager
and Android build control the duration and scope of its authorization.

## Build requirements

Install Flutter stable with Dart 3.3+, then create platform scaffolding. The Android Kotlin bridge is included at `android/app/src/main/kotlin/com/example/temp_root_manager/MainActivity.kt`; if your generated Android namespace differs, move the file and update its package declaration to match:

```bash
flutter create --platforms=android,windows,linux,macos .
flutter pub get
flutter analyze
flutter test
```

Platform requirements:
- Android: Android SDK / platform tools.
- Windows: Visual Studio with Desktop development with C++.
- Linux: GTK development libraries and C++ toolchain.
- macOS: Xcode and command-line tools.

Desktop ADB functions require Android Platform Tools (`adb`) on PATH. Enable
USB debugging on the Android device and accept its authorization prompt.

## Build release packages

```bash
flutter build apk --release
flutter build windows --release
flutter build linux --release
flutter build macos --release
```

## 128 MB packaging goal

128 MB is a target, not a guaranteed cross-platform artifact size. Each OS and
architecture has a separate release build. Measure each output independently;
avoid bundling debug symbols and unnecessary assets in release packages.
