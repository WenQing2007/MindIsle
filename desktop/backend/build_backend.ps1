# MindIsle 桌面版——后端打包脚本（PyInstaller）
# 作用：把 FastAPI 后端打成独立的 backend.exe（放置在 desktop/backend/dist/backend/）
$ErrorActionPreference = "Stop"

# 本脚本位于 desktop/backend/build_backend.ps1
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$projRoot  = Split-Path -Parent (Split-Path -Parent $scriptDir)   # .../MindIsle

Push-Location $projRoot
try {
    Write-Host "[1/3] 检查/安装 PyInstaller ..." -ForegroundColor Cyan
    python -m pip install --disable-pip-version-check --upgrade pyinstaller 2>&1 | Out-Host

    Write-Host "[2/3] 切入 desktop/backend 并执行打包 ..." -ForegroundColor Cyan
    Push-Location $scriptDir
    try {
        python -m PyInstaller --noconfirm --clean --distpath dist --workpath build ..\..\desktop\backend\backend.spec 2>&1 | Out-Host
    } finally {
        Pop-Location
    }

    Write-Host "[3/3] 完成。" -ForegroundColor Green
    Write-Host "后端产物: $scriptDir\dist\backend\backend.exe" -ForegroundColor Green
} finally {
    Pop-Location
}
