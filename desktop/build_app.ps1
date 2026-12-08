# MindIsle 桌面版——一键构建脚本
# 流程：PyInstaller 打包后端 → npm 安装依赖 → electron-builder 生成 Windows 安装包
$ErrorActionPreference = "Stop"

$desktop = Split-Path -Parent $MyInvocation.MyCommand.Path   # .../desktop
# 若 Node 不在 PATH，则将常见安装目录临时加入
if (-not (Get-Command npm -ErrorAction SilentlyContinue)) {
    $nodeDir = "C:\Program Files\nodejs"
    if (Test-Path "$nodeDir\npm.cmd") { $env:PATH = "$nodeDir;" + $env:PATH }
}

Push-Location $desktop
try {
    # 未签名构建：关闭签名自动发现与 exe 资源编辑，
    # 避免 electron-builder 因普通权限无法解压 winCodeSign（符号链接）而中止。
    $env:CSC_IDENTITY_AUTO_DISCOVERY = "false"
    # 国内网络加速 Electron / electron-builder 二进制下载（不影响其他地区，可随时移除）。
    $env:ELECTRON_MIRROR = "https://npmmirror.com/mirrors/electron/"
    $env:ELECTRON_BUILDER_BINARIES_MIRROR = "https://npmmirror.com/mirrors/electron-builder-binaries/"

    Write-Host "[1/3] 打包后端 (PyInstaller) ..." -ForegroundColor Cyan
    & ".\backend\build_backend.ps1"
    if ($LASTEXITCODE -ne 0) { throw "后端打包失败" }

    Write-Host "[2/3] 安装 Electron 依赖 ..." -ForegroundColor Cyan
    if (-not (Test-Path node_modules)) {
        npm install --no-audit --no-fund 2>&1 | Out-Host
    }

    Write-Host "[3/3] electron-builder 生成 Windows 安装包 ..." -ForegroundColor Cyan
    if (-not (Test-Path "node_modules\.bin\electron-builder.cmd")) {
        throw "electron-builder 未安装，请检查 npm install 结果"
    }
    npm run dist 2>&1 | Out-Host

    Write-Host "构建完成！安装包位于: $desktop\release\" -ForegroundColor Green
} finally {
    Pop-Location
}
