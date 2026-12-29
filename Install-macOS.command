#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
trap 'rc=$?; if [ -t 0 ]; then read -r -p "按回车退出…" _ || true; fi; exit "$rc"' EXIT
fail() { echo "$*" >&2; exit 1; }
confirm() { local answer; read -r -p "$1 [y/N] " answer && [[ "$answer" = y || "$answer" = Y ]]; }
pkg=com.autowifiadb.connects
apk="$PWD/apk/$pkg.apk"
expected=2a8c48f649846bbe23a0aac18443c72cd4a96733b369be7bd56ba2d87f16a7cb
actual=$(shasum -a 256 "$apk" | awk '{print $1}')
[[ "$actual" = "$expected" ]] || fail "APK 校验失败，请重新下载完整发布包。"
cache="$HOME/Library/Caches/AutoWifiADB"
adb=""
for tool in "$PWD/platform-tools/adb" "${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb" "$cache/platform-tools/adb" "$(command -v adb || true)" /opt/homebrew/bin/adb /usr/local/bin/adb; do
    if [[ -x "$tool" && -f "$tool" ]]; then adb="$tool"; break; fi
done
if [[ -z "$adb" ]]; then
    echo '需要 Google Android Platform-Tools。下载及条款 https://developer.android.com/tools/releases/platform-tools'
    confirm '同意条款并从 Google 下载到本机缓存？' || exit 0
    mkdir -p "$cache"
    curl -fL --proto '=https' --proto-redir '=https' https://dl.google.com/android/repository/platform-tools-latest-darwin.zip -o "$cache/tools.zip"
    unzip -qo "$cache/tools.zip" -d "$cache"
    adb="$cache/platform-tools/adb"
fi
echo '请只连接一台 USB 头显，在头显内允许 USB 调试。'
serial=$("$adb" -d get-serialno) || fail '找不到唯一已授权的 USB 设备，请确认授权后重试。'
[[ -n "$serial" && "$serial" != unknown ]] || fail '无法识别设备。'
device() { "$adb" -s "$serial" "$@"; }
model=$(device shell getprop ro.product.model)
echo "目标设备 $model ($serial)   应用 $pkg"
echo '将授予持久的 WRITE_SECURE_SETTINGS 权限，可修改系统安全设置。此应用会自动开启无线调试，请仅在可信网络使用。'
confirm '确认设备并安装授权？' || exit 0
result=$(device install -r "$apk") || fail "安装失败，请检查签名。$result"
echo "$result" | grep -Eq '^Success[[:space:]]*$' || fail "安装失败，未继续授权。$result"
device shell pm grant "$pkg" android.permission.WRITE_SECURE_SETTINGS || fail '系统拒绝授权。'
device shell dumpsys package "$pkg" | grep -E 'android\.permission\.WRITE_SECURE_SETTINGS:[[:space:]]+granted=true' >/dev/null || fail '权限校验失败。'
device shell am start -W -n "$pkg/.Main" | grep -E 'Status:[[:space:]]+ok' >/dev/null || fail '应用启动失败。'
for ((i=0; i<10; i++)); do
    if device shell dumpsys activity services "$pkg" | grep 'isForeground=true' >/dev/null && [[ "$(device shell settings get global adb_wifi_enabled)" = 1 ]]; then
        echo '安装授权成功，前台服务运行中，无线调试开关已打开。请在头显确认网络信任，首次使用需配对电脑。'
        exit 0
    fi
    sleep 2
done
fail '安装授权完成，尚未确认服务和无线调试开关。请检查 Wi-Fi、网络信任及应用的自动恢复开关。'
