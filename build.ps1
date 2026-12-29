# Requires PowerShell 7.3+, JDK 17+ and Android SDK.
param(
    [string]$Sdk = $env:ANDROID_HOME,
    [string]$Tools,
    [string]$Keystore
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
if ($PSVersionTable.PSVersion -lt [version]'7.3') { throw 'Run with pwsh 7.3+' }
if (!$Sdk) { throw 'Set ANDROID_HOME or pass -Sdk' }
if (!$Tools) { $Tools = Join-Path $Sdk 'build-tools/36.0.0' }
$platform = Join-Path $Sdk 'platforms/android-35/android.jar'
$work = Join-Path $PSScriptRoot ('build/' + [guid]::NewGuid().ToString('N'))
$classes = Join-Path $work classes
$dex = Join-Path $work dex
New-Item -ItemType Directory -Path $classes,$dex | Out-Null
$files = (Get-ChildItem "$PSScriptRoot/src" -Recurse -Filter '*.java').FullName
javac --release 8 -encoding UTF-8 -cp $platform -d $classes @files
jar cf "$work/classes.jar" -C $classes .
java -cp "$Tools/lib/d8.jar" com.android.tools.r8.D8 --min-api 26 --lib $platform --output $dex "$work/classes.jar"
& "$Tools/aapt" package -f -M "$PSScriptRoot/AndroidManifest.xml" -S "$PSScriptRoot/res" -I $platform -F "$work/unsigned.apk" $dex
& "$Tools/zipalign" -f 4 "$work/unsigned.apk" "$work/aligned.apk"
if (!$Keystore) {
    Write-Host "Unsigned APK: $work/aligned.apk"
    return
}
$apk = "$work/com.autowifiadb.connects.apk"
java -jar "$Tools/lib/apksigner.jar" sign --ks $Keystore --v4-signing-enabled false --out $apk "$work/aligned.apk"
java -jar "$Tools/lib/apksigner.jar" verify $apk
Get-FileHash $apk -Algorithm SHA256
