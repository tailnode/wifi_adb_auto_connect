# PICO Space Pro 无线 ADB

简体中文 | [English](README.en.md)

<img src="res/drawable-nodpi/icon.png" width="112" alt="无线 ADB 图标">

头显重启、亮屏或重新连接 Wi-Fi 时，应用会尝试打开 Android 无线调试。适用于已开启开发者模式且允许 ADB 授权的设备。包名为 `com.autowifiadb.connects`。

## PICO Space Pro 的开机自启动与包名

**建议保留包名末尾的 `.connects`。** 在我们测试的 PICO Space Pro（PICO OS 6.4.0）上，系统似乎会根据 Android 包名决定是否允许开机广播启动应用。本项目使用的 `com.autowifiadb.connects` 已在重启后成功恢复无线调试。这里的后缀指 Android 包名的一部分，修改 APK 文件名没有作用。

我们还用五个功能相同、包名不同的测试应用做了一次重启对照测试。每个应用都在重启前打开过一次。

| 测试包名 | 收到 `BOOT_COMPLETED` |
| --- | --- |
| `com.ym.connects` | 是 |
| `com.ym.reconnects` | 是 |
| `local.spacepro.ym.connect` | 否，系统拦截了进程启动 |
| `local.spacepro.ym.abcconnects` | 是 |
| `local.spacepro.ym.connectsabc` | 是 |

**具体匹配规则尚未确定。** `connectsabc` 也成功了，因此无法断定包名必须以 `connects` 结尾，也无法保证包含它就一定能启动。修改包名或升级系统后，建议重新实测。

这里的自启动指应用收到开机广播并执行后台任务。测试中，系统拦截了四个收到广播的应用自动打开界面的请求。恢复无线调试无需弹出界面。

## 首次安装

1.2 版没有应用窗口、桌面入口或暂停开关。安装工具会在授权后直接启动服务。系统可能显示前台服务通知，点击可进入系统应用详情。仅安装 APK 无法完成首次设置。

下载完整 ZIP 并解压，保留目录结构。先让头显连上可信 Wi-Fi，开启 USB 调试，通过数据线连接电脑。只连接一台 USB 调试设备，并在头显内允许这台电脑调试。

| 系统 | 操作 |
| --- | --- |
| Windows | 双击 `Install-Windows.cmd`。如果 Windows 阻止了下载的脚本，核对来源和内容后，在 ZIP 文件属性中选择“解除锁定”并重新解压。 |
| macOS | 双击 `Install-macOS.command`。如果缺少执行权限，在终端进入解压目录，运行 `bash Install-macOS.command`。 |

1. 工具优先查找本机的 adb。没有时会询问是否从 Google 下载 [Android Platform-Tools](https://developer.android.com/tools/releases/platform-tools)。离线安装可提前把对应平台的 `platform-tools` 目录放在启动文件旁。
2. 核对显示的型号和序列号，输入 **y** 并回车。工具校验随附 APK、覆盖安装、授予权限、直接启动服务，检查前台服务与无线调试开关。若签名冲突，工具会停止，不会卸载已有应用。
3. 在头显里确认当前 Wi-Fi 的信任提示。如电脑还未配对，在头显的无线调试页面选择使用配对码配对，在电脑上按 [Android 配对说明](https://developer.android.com/tools/adb#connect-to-a-device-over-wi-fi) 操作。配对端口和连接端口可能不同。

```sh
adb pair 头显IP:配对端口
adb connect 头显IP:连接端口
adb devices -l
```

以上命令在 adb 所在目录运行，Windows PowerShell 可用 `.\adb.exe`，macOS 可用 `./adb`。配对码按提示输入。确认拔掉 USB 后仍能连接，再进行日常无线使用。

## 使用与权限

- 安装工具授予持久的 `WRITE_SECURE_SETTINGS`，该权限允许修改系统安全设置。此版本只写入 `adb_wifi_enabled`。仅在可信设备和网络上使用。应用没有限定 Wi-Fi 名称，换网时也会尝试开启调试，系统可能再次要求信任网络。
- 应用负责恢复头显开关。电脑自动发现取决于配对、网络和 mDNS，端口可能变化。工具的成功提示仅表示本机权限、服务和开关检查通过。
- 授权后默认自动恢复，包括从旧版暂停状态升级。强行停止后需重新启动服务。卸载后重装需要再次授权。
- 要停用，请用 USB 连接一台已授权的头显，执行以下命令，然后在系统设置中关闭无线调试。也可以直接卸载。

```sh
adb -d shell am force-stop com.autowifiadb.connects
adb -d shell pm revoke com.autowifiadb.connects android.permission.WRITE_SECURE_SETTINGS
```

重新运行安装工具即可恢复授权并启动服务。如果只是强行停止且授权仍在，执行 `adb -d shell am start-foreground-service -n com.autowifiadb.connects/.Watch` 即可。

## 源码和构建

`src/` 是 Java 源码，`res/` 包含图标，`AndroidManifest.xml` 声明服务、广播接收器和权限。预编译 APK 位于 [apk 目录](apk/com.autowifiadb.connects.apk)。

准备 PowerShell 7.3+、JDK 17 或 21、Android SDK Platform 35 和 Build-Tools 36.0.0。将 JDK 加入 PATH 并设置 ANDROID_HOME。运行以下命令生成对齐的未签名包，输出位于 build 下的独立目录。

```powershell
pwsh -File ./build.ps1
```

如需签名，使用自己的密钥库并在提示时输入密码。

```powershell
pwsh -File ./build.ps1 -Keystore /path/to/release.jks
```

发布私钥未包含在项目中。新密钥无法直接覆盖其他签名的已安装版本。自行发布时先替换 apk 目录中的文件，再同步更新两个安装脚本内的 SHA-256 校验值。维护 Git 仓库时可执行 `git update-index --chmod=+x Install-macOS.command` 保留 macOS 启动文件的执行权限。

## 验证范围

1.2 版已在头显验证覆盖升级、授权保留、无桌面入口和服务启动。1.0 版在 PICO OS 6.4.0 上验证了开机和休眠唤醒恢复，均通过无线端口执行过 ADB 命令。测试时 USB 线仍连接。安装脚本通过模拟 ADB 流程测试，尚未在原生 macOS 上实测。首次换网、其他系统版本及长期深度休眠未验证。
