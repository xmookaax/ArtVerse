param(
    [ValidateSet("preview","web","apk","test")][string]$Target = "preview"
)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
if ($Target -eq 'preview') {
    if (!(Test-Path build/web/main.dart.js)) { throw 'Build the web app first with ./tool/artverse.ps1 web' }
    node tool/preview.cjs
    exit $LASTEXITCODE
}
if (!(Get-Command flutter -ErrorAction SilentlyContinue) -and (Test-Path "$HOME/flutter/bin/flutter.bat")) {
    $env:Path = "$HOME\flutter\bin;$env:Path"
}
if ($Target -eq 'test') {
    flutter test
    exit $LASTEXITCODE
}
$config = if ($Target -eq 'apk') { 'android.local.json' } else { 'web.local.json' }
if (!(Test-Path $config)) { throw "Missing $config. Follow the Firebase setup in README.md." }
if ($Target -eq 'apk' -and (Test-Path .tools/sdk/platform-tools/adb.exe)) {
    $env:ANDROID_HOME = (Resolve-Path .tools/sdk).Path
}
flutter build $Target --release "--dart-define-from-file=$config"
exit $LASTEXITCODE

