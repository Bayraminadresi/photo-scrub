# Builds the release APK and checks it for INTERNET / ACCESS_NETWORK_STATE permissions.
# Usage: powershell -File tool\check_permissions.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

Write-Host 'Building release APK...'
& flutter build apk --release
if ($LASTEXITCODE -ne 0) { Write-Host 'FAIL: build failed'; exit 1 }

$sdk = $env:ANDROID_HOME
if ([string]::IsNullOrEmpty($sdk)) { $sdk = Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
$bt = Join-Path $sdk 'build-tools'
if (-not (Test-Path $bt)) { Write-Host "FAIL: build-tools not found ($bt)"; exit 1 }
$latest = Get-ChildItem $bt -Directory | Sort-Object { try { [version]($_.Name -replace '-.*$', '') } catch { [version]'0.0' } } | Select-Object -Last 1
$aapt = Join-Path $latest.FullName 'aapt.exe'
if (-not (Test-Path $aapt)) { Write-Host "FAIL: aapt.exe not found ($aapt)"; exit 1 }

$apk = Join-Path $root 'build\app\outputs\flutter-apk\app-release.apk'
if (-not (Test-Path $apk)) { Write-Host "FAIL: APK not found ($apk)"; exit 1 }

$out = & $aapt dump permissions $apk
$out | ForEach-Object { Write-Host $_ }

$bad = $out | Where-Object { $_ -match "android\.permission\.(INTERNET|ACCESS_NETWORK_STATE)'?\s*$" -or $_ -match "name='android\.permission\.(INTERNET|ACCESS_NETWORK_STATE)'" }
if ($bad) {
    Write-Host ''
    Write-Host 'FAIL: forbidden permission found:'
    $bad | ForEach-Object { Write-Host "  $_" }
    exit 1
}
Write-Host ''
Write-Host 'OK'
exit 0
