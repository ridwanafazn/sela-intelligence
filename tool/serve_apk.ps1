param(
    [int]$Port = 8097
)

$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root "build\dist"

if (-not (Test-Path (Join-Path $dist "SELA-1.2.0-release.apk"))) {
    throw "APK not found in $dist. Run the release build first."
}

Write-Host "Serving $dist"
Write-Host "  Local: http://127.0.0.1:$Port/"
Write-Host "  LAN:   http://192.168.0.106:$Port/"
python -m http.server $Port --bind 0.0.0.0 --directory $dist
