# PICO Space Pro 无线 ADB 开发交接

这是给后续 AI 和维护者的项目记忆。首次接手时先读本文件、[中文说明](README.md)和 [English README](README.en.md)，再用 `git status -sb`、`git log -3 --oneline` 核对工作区。本文基线是提交 `15971b5` 的 **v1.2（versionCode 3）**。如果后续代码有变化，以当前清单、源码和实测为准。对维护者默认使用中文。

## 用户希望保留的行为

- PSP 在这里指 **PICO Space Pro**。目标是首次安装授权后，在已信任的 Wi-Fi 上重启或唤醒头显也能恢复无线 ADB，无需重新插 USB。
- **纯后台运行**是明确的产品选择。1.0 有界面，1.1 在本机试过小面板，1.2 移除了 Activity、桌面入口和暂停开关。不要因找不到 `Main.java` 就补回界面。系统前台服务通知保留，点击进入应用详情。
- 头显端只恢复系统无线调试开关。电脑的配对、发现、连接是另一件事。端口会变化，不要硬编码 IP、序列号或 5555。新电脑可能需要配对，新网络可能需要在头显确认信任。
- 维护 Windows 和 macOS 安装工具、中英文说明和可直接安装的 APK。公开仓库为 [tailnode/wifi_adb_auto_connect](https://github.com/tailnode/wifi_adb_auto_connect)，主分支 `main`。

## 为什么保留这个包名

保留 `com.autowifiadb.connects`。PICO OS 6.4.0 上曾做过一次五包重启对照实验。各包安装后都打开过一次，结果如下。

| Android 包名 | 开机广播 |
| --- | --- |
| `com.ym.connects` | 收到 |
| `com.ym.reconnects` | 收到 |
| `local.spacepro.ym.connect` | 被系统 ProcessIntercept 拦截 |
| `local.spacepro.ym.abcconnects` | 收到 |
| `local.spacepro.ym.connectsabc` | 收到 |

建议沿用已验证的 `.connects` 后缀。最后一项也成功了，无法断言严格后缀匹配或任意包含该字符串都能通过。改 APK 文件名不影响包名。四个收到广播的测试包尝试弹窗时均遇到 `BAL_BLOCK`，这和广播接收失败是两种情况。改包名、升级固件或调整 target SDK 后要重新验证。

## 代码入口与边界

- [AndroidManifest.xml](AndroidManifest.xml) 定义 min SDK 28、target SDK 34。无 Launcher。服务 `.Watch` 为 `specialUse` 前台服务，导出供 ADB shell 调用，调用方须持有 `android.permission.DUMP`。这个限制用于保护服务入口，不能把它当成要授给应用的权限。
- [Boot.java](src/com/autowifiadb/connects/Boot.java) 收到 `BOOT_COMPLETED` 或 `MY_PACKAGE_REPLACED` 后检查授权，再启动服务。覆盖升级和全新安装走不同路径。
- [Watch.java](src/com/autowifiadb/connects/Watch.java) 监听 `SCREEN_ON`、`USER_PRESENT` 和 Wi-Fi 网络可用事件。每次触发取消上一轮待执行检查，立即检查一次，并在 2.5、8、20、45 秒后复查。没有持续轮询。授权有效时返回 `START_STICKY`，仍需考虑系统回收和用户强行停止。
- 只在有 Wi-Fi 网络且开关未开启时写入 `Settings.Global.adb_wifi_enabled = 1`。目前不按 SSID 筛选，仅在可信网络使用。开关值为 1 不能证明无线端口可用。
- [Windows 入口](Install-Windows.cmd) 调用 [PowerShell 脚本](scripts/install.ps1)，[macOS 入口](Install-macOS.command) 使用 Bash。两者均核对 APK 哈希、选择唯一 USB 设备、显示目标并确认、覆盖安装、授权、直接启动服务、检查授权和运行状态。保留设备确认和签名冲突时停止的行为。

## 首次安装、恢复与排查

仅侧载 APK 无法完成首次设置。使用 README 中的安装工具，或在设备所有者同意、只有一台已授权 USB 设备时按下面的顺序操作。`WRITE_SECURE_SETTINGS` 是持久且范围较广的权限。卸载重装要重新授权，同签名升级后核实权限是否保留。

```sh
adb -d install -r apk/com.autowifiadb.connects.apk
adb -d shell pm grant com.autowifiadb.connects android.permission.WRITE_SECURE_SETTINGS
adb -d shell am start-foreground-service -n com.autowifiadb.connects/.Watch
```

若仅被强行停止且授权仍在，只需最后一条。要停用，按 README 强行停止、撤销权限并手动关闭无线调试。安装工具不应自动卸载来解决签名冲突。

排查时将 `SERIAL` 替换为已确认的 USB 序列号或无线连接端点。下列命令只读。公开日志前删去设备标识和网络信息。

```sh
adb devices -l
adb -s SERIAL shell dumpsys package com.autowifiadb.connects
adb -s SERIAL shell dumpsys activity services com.autowifiadb.connects
adb -s SERIAL shell settings get global adb_wifi_enabled
adb -s SERIAL shell settings get global boot_count
adb -s SERIAL logcat -d -s WifiAdbWatch:I
adb mdns services
```

分别检查 `WRITE_SECURE_SETTINGS: granted=true`、`isForeground=true`、开关值和触发日志。找到目标设备的 `_adb-tls-connect._tcp` 后执行 `adb connect IP:PORT` 和 `adb -s IP:PORT shell settings get global boot_count`，确认实际无线命令成功。配对端口与连接端口可能不同。

## 构建和发布

1. 本项目直接使用 [build.ps1](build.ps1)，无需 Gradle。准备 PowerShell 7.3+、JDK 17 或 21、Android SDK Platform 35 和 Build-Tools 36.0.0，配置 PATH 和 ANDROID_HOME。运行 `pwsh -File ./build.ps1` 生成未签名包。可用 `-Sdk` 指定 SDK 根目录、`-Tools` 指定具体 Build-Tools 目录。输出在 `build/<随机目录>/`。
2. 版本升级时修改清单中的 versionCode 和 versionName。正式签名用 `pwsh -File ./build.ps1 -Keystore /path/to/release.jks`，按提示输入密码。原签名材料由维护者在仓库外保管。旧开发机使用 Windows DPAPI 保护密码，换机器或清理临时目录前先确认有可恢复的安全备份。仅有 GitHub 源码和 APK 无法恢复私钥。
3. 用 `apksigner verify --print-certs` 比对新旧 APK。当前发布证书 SHA-256 为 `7a15cb3c7350eb6cc01af79c9ac44ce48790a335ba33f65453de506a69fb12ad`。没有原私钥时可以构建测试包，不要用新密钥覆盖仓库发布包或删除用户设备上的旧版。
4. 将签名包复制到 `apk/com.autowifiadb.connects.apk`。运行 `Get-FileHash apk/com.autowifiadb.connects.apk -Algorithm SHA256`，把 **APK 文件哈希** 同步到两份安装脚本。它和上面的证书指纹不同。保持 macOS 脚本 LF、Git 模式 100755，Windows PowerShell 脚本使用 UTF-8 BOM。
5. 更新两份 README 和本文件中的版本、行为与验证范围。提交前运行 `git diff --check` 并审阅待提交清单。不要上传密钥库、密码、DPAPI 文件、ADB 密钥、配对码、原始设备日志或个人路径。

## 实测事实与下一轮验证

| 版本 | 已验证 | 仍需注意 |
| --- | --- | --- |
| 1.0 | PICO OS 6.4.0 上休眠唤醒和重启均出现 `wifi_adb 0 -> 1`，两次都通过无线端口执行过命令 | USB 线当时仍连接。安装器旧流程用模拟 ADB 测过 |
| 1.1 | 本机覆盖升级、保留权限、界面尺寸和服务运行 | 仅作历史记录，未作为独立版本推送 |
| 1.2 | 从 1.1 覆盖升级，保留权限，收到 `MY_PACKAGE_REPLACED`，直接启动服务成功，无桌面入口 | 当时开关为 `1 -> 1`。尚未验证此版本从关闭状态恢复，也未完整实测新版双平台安装器 |

下一轮优先验证全新安装和无 USB 重启。用已获授权的测试设备，避免旧测试包同时恢复开关。预先保留可用的 USB 恢复手段，避免无线断开后无法排查。记录重启前后 boot_count、实际休眠与唤醒状态、触发事件、开关变化、无线命令结果。观察自启动期间不要手动启动服务，以免误判。再测新 Wi-Fi、长时间深度休眠、原生 macOS 与 Windows 安装流程。把实测结果和未验证项分开记录。
