$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path

Push-Location $scriptDir
try {
    Write-Host "[1/3] Installing PyInstaller ..." -ForegroundColor Cyan
    python -m pip install --disable-pip-version-check --upgrade pyinstaller 2>&1 | Out-Host

    Write-Host "[2/3] Running PyInstaller build ..." -ForegroundColor Cyan
    python -m PyInstaller --noconfirm --clean --distpath dist --workpath build backend.spec 2>&1 | Out-Host

    Write-Host "[3/3] Done." -ForegroundColor Green
    Write-Host "Output: $scriptDir\dist\backend\backend.exe" -ForegroundColor Green
} finally {
    Pop-Location
}