# Wireless ADB for PICO Space Pro

[简体中文](README.md) | English

<img src="res/drawable-nodpi/icon.png" width="112" alt="Wireless ADB icon">

This app tries to turn Android wireless debugging back on when your headset boots, wakes up, or reconnects to Wi-Fi. It requires developer mode and a computer authorized for ADB. The notification and installer prompts are in Chinese.

## How the package name affects startup on PICO Space Pro

**We recommend keeping the `.connects` suffix.** On the PICO Space Pro we tested with PICO OS 6.4.0, the system appeared to use the Android package name when deciding whether a boot broadcast could start an app. This app uses `com.autowifiadb.connects` and successfully restored wireless debugging after a reboot. Renaming the APK file has no effect on the Android package name.

We also installed five test apps with the same behavior and different package names. We opened each app once, rebooted the headset once, and checked which apps received the boot broadcast.

| Test package | Received `BOOT_COMPLETED` |
| --- | --- |
| `com.ym.connects` | Yes |
| `com.ym.reconnects` | Yes |
| `local.spacepro.ym.connect` | No, the system blocked process startup |
| `local.spacepro.ym.abcconnects` | Yes |
| `local.spacepro.ym.connectsabc` | Yes |

**The exact matching rule is unknown.** Since `connectsabc` also worked, the results do not establish a strict suffix requirement. They also do not guarantee that every name containing `connects` will work. Repeat the reboot test after changing the package name or updating the headset OS.

Here, automatic startup means the app can receive the broadcast and run background tasks. The system blocked all four receivers from opening a window automatically. Restoring wireless debugging requires no window.

## First installation

Version 1.2 has no app window, launcher entry, or pause switch. The installer starts the service after authorization. Android may show a foreground service notification that opens system app details. Installing the APK alone does not complete initial setup.

Download the full ZIP and extract it with the folder structure intact. Connect the headset to a trusted Wi-Fi network, enable USB debugging, and connect it to your computer with a data cable. Connect only one USB debugging device. Approve the computer in the headset.

| System | Instructions |
| --- | --- |
| Windows | Double-click `Install-Windows.cmd`. If Windows blocks the scripts, verify the source and contents before selecting **Unblock** in the ZIP file properties and extracting it again. |
| macOS | Double-click `Install-macOS.command`. If it lacks execute permission, open Terminal in the extracted folder and run `bash Install-macOS.command`. |

1. The installer looks for adb locally. If missing, it asks for permission to download [Android Platform-Tools](https://developer.android.com/tools/releases/platform-tools) from Google. For offline installation, place the appropriate `platform-tools` folder beside the installer.
2. Check the device model and serial number. Enter **y** to approve installation and permission changes. The installer verifies the bundled APK, installs or updates it, grants permission, starts the service directly, and checks the foreground service and wireless debugging switch. A signature mismatch stops installation and leaves the existing app installed.
3. Approve the Wi-Fi network in the headset if prompted. If the computer is new, select **Pair device with pairing code** under wireless debugging and follow the [Android pairing instructions](https://developer.android.com/tools/adb#connect-to-a-device-over-wi-fi). The pairing and connection ports may differ.

```sh
adb pair HEADSET_IP:PAIRING_PORT
adb connect HEADSET_IP:CONNECTION_PORT
adb devices -l
```

Replace the placeholders with the values shown on the headset. Enter the pairing code when prompted. From the adb folder, use `.\adb.exe` in Windows PowerShell or `./adb` in macOS Terminal. Unplug USB and verify the wireless connection.

## Permissions and daily use

- The installer grants persistent `WRITE_SECURE_SETTINGS` access, which allows changes to secure system settings. This version writes only `adb_wifi_enabled`. Use trusted devices and networks. The app attempts to enable debugging on any Wi-Fi network. Android may ask you to trust a new network.
- The installer checks permission, service status, and the debugging switch. Wireless discovery depends on pairing, networking, and mDNS. The port may change.
- Recovery is automatic after authorization, even if paused in an older version. After a force stop, restart the service. Reinstalling after removal requires authorization again.
- To disable recovery, connect one authorized headset over USB, run the following commands, then turn off wireless debugging in system settings. You can also uninstall the app.

```sh
adb -d shell am force-stop com.autowifiadb.connects
adb -d shell pm revoke com.autowifiadb.connects android.permission.WRITE_SECURE_SETTINGS
```

Rerun the installer to grant permission and start the service again. After a force stop with permission intact, run `adb -d shell am start-foreground-service -n com.autowifiadb.connects/.Watch`.

## Building from source

Java sources are in `src/`, the icon is in `res/`, and `AndroidManifest.xml` declares the service, receiver, and permissions. The [prebuilt APK](apk/com.autowifiadb.connects.apk) is included.

Install PowerShell 7.3+, JDK 17 or 21, Android SDK Platform 35, and Build-Tools 36.0.0. Add the JDK to PATH and set ANDROID_HOME. This command produces an aligned, unsigned APK in a separate directory under `build/`.

```powershell
pwsh -File ./build.ps1
```

To sign the build, supply your own keystore and enter the password when prompted.

```powershell
pwsh -File ./build.ps1 -Keystore /path/to/release.jks
```

The release signing key is private. A build signed with a different key cannot update the installed release in place. When distributing a custom build, replace the APK in `apk/` and update the SHA-256 values in both installers. To preserve the macOS executable bit in Git, run `git update-index --chmod=+x Install-macOS.command`.

## Test coverage

Version 1.2 was tested on the headset for in-place upgrade, permission retention, absence of a launcher activity, and service startup. Version 1.0 restored wireless debugging after reboot and wake on PICO OS 6.4.0. We ran ADB commands over Wi-Fi in both tests while the USB cable remained connected. The installers were tested with a simulated ADB device. Native macOS, switching to a new Wi-Fi network, other OS versions, and prolonged deep sleep remain untested.
