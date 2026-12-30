$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$package = 'com.autowifiadb.connects'
$apk = Join-Path $root "apk\$package.apk"
$permission = 'android.permission.WRITE_SECURE_SETTINGS'

function Find-Adb {
    $cached = Join-Path $env:LOCALAPPDATA 'AutoWifiADB\platform-tools\adb.exe'
    $candidates = @("$root\platform-tools\adb.exe", "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe", $cached)
    if ($env:ANDROID_HOME) { $candidates += "$env:ANDROID_HOME\platform-tools\adb.exe" }
    foreach ($file in $candidates) { if (Test-Path -LiteralPath $file -PathType Leaf) { return $file } }
    $found = Get-Command adb.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($found) { return $found.Source }
    Write-Host '需要 Google Android Platform-Tools。下载及条款 https://developer.android.com/tools/releases/platform-tools'
    if ((Read-Host '同意条款并从 Google 下载到本机缓存？[y/N]') -ne 'y') { throw '已取消下载。' }
    $dir = Split-Path (Split-Path $cached)
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $zip = Join-Path $dir 'tools.zip'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -UseBasicParsing -Uri 'https://dl.google.com/android/repository/platform-tools-latest-windows.zip' -OutFile $zip
    Expand-Archive -LiteralPath $zip -DestinationPath $dir -Force
    return $cached
}
function Invoke-Headset {
    $out = & $adb -s $serial @args
    if ($LASTEXITCODE -ne 0) { throw "ADB 操作失败。请检查 USB 授权、设备连接和应用签名。$out" }
    return ($out -join [Environment]::NewLine).Trim()
}
try {
    if ((Get-FileHash -LiteralPath $apk -Algorithm SHA256).Hash -ne 'F49EA7975B33D26138C442EF426D02D493EFFA12C6C65793FD70D5C703BA3114') { throw 'APK 校验失败，请重新下载完整发布包。' }
    $adb = Find-Adb
    Write-Host '请只连接一台 USB 头显，在头显内允许 USB 调试。'
    $serial = & $adb -d get-serialno
    if ($LASTEXITCODE -ne 0 -or !$serial -or $serial -eq 'unknown') { throw '未找到唯一已授权的 USB 设备。请确认授权后重试。' }
    $model = Invoke-Headset shell getprop ro.product.model
    Write-Host "目标设备 $model ($serial)   应用 $package"
    Write-Host '将安装并授予持久的 WRITE_SECURE_SETTINGS 权限，可修改系统安全设置。此应用会自动开启无线调试，请仅在可信网络使用。'
    if ((Read-Host '确认设备并安装授权？[y/N]') -ne 'y') { exit 0 }
    $result = Invoke-Headset install -r $apk
    if ($result -notmatch '(?m)^Success\s*$') { throw "安装失败，未继续授权。$result" }
    Invoke-Headset shell pm grant $package $permission
    if ((Invoke-Headset shell dumpsys package $package) -notmatch 'android\.permission\.WRITE_SECURE_SETTINGS:\s+granted=true') { throw '权限校验失败。' }
    if ((Invoke-Headset shell am start-foreground-service -n "$package/.Watch") -match 'Error|Exception') { throw '后台服务启动失败。' }
    for ($i=0; $i -lt 10; $i++) {
        $service = Invoke-Headset shell dumpsys activity services $package
        if ($service -match 'isForeground=true' -and (Invoke-Headset shell settings get global adb_wifi_enabled) -eq '1') {
            Write-Host '安装授权成功，前台服务运行中，无线调试开关已打开。请在头显确认网络信任，首次使用需配对电脑。' -ForegroundColor Green
            exit 0
        }
        Start-Sleep -Seconds 2
    }
    throw '安装授权完成，尚未确认服务和无线调试开关。请检查 Wi-Fi、网络信任及后台服务权限。'
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}
