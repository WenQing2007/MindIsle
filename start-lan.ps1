# ===========================================================================
# MindIsle 局域网一键启动（适合“同一校园网/局域网内，别人也能打开使用”）
#   - 自动补 .env、装依赖
#   - 后台启动后端 uvicorn 0.0.0.0:8000
#   - 后台启动前端 Vite 0.0.0.0:5173（重要：必须绑定 0.0.0.0，别人才能连）
#   - 自动放行防火墙 5173/8000（非管理员时弹出 UAC，请点“是”）
#   - 就绪后打开浏览器并打印“发给同学”的地址
# 用法（项目根）:  .\start-lan.ps1     （若提示去管理员，可右键“用 PowerShell 运行”）
# 注意：你的电脑必须保持开机、此脚本/后端进程常驻，同学才能访问。
# ===========================================================================
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
# ===========================================================================
$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
Set-Location $Root

# ---- 1. 准备 .env ----
if (-not (Test-Path (Join-Path $Root '.env'))) {
    Copy-Item (Join-Path $Root '.env.example') (Join-Path $Root '.env')
    Write-Host '[start] .env created from .env.example' -ForegroundColor Yellow
}

# ---- 2. Node on PATH ----
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    if (Test-Path "$env:ProgramFiles\nodejs\node.exe") { $env:Path = "$env:ProgramFiles\nodejs;" + $env:Path }
}

# ---- 3. 依赖 ----
Write-Host '[start] checking backend deps...' -ForegroundColor Cyan
python -c "import fastapi, uvicorn, fpdf" 2>$null
if ($LASTEXITCODE -ne 0) { pip install -r (Join-Path $Root 'requirements.txt') } else { Write-Host '[start] backend deps ready' -ForegroundColor Green }

$Frontend = Join-Path $Root 'Mindlsle_fronted\frontend'
if (-not (Test-Path (Join-Path $Frontend 'node_modules'))) {
    Write-Host '[start] installing frontend deps (first run)...' -ForegroundColor Yellow
    Push-Location $Frontend; npm install; Pop-Location
}

# ---- 4. 防火墙放行（需管理员；非管理员时提权调用） ----
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent())
    .IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host '[start] 尝试放行防火墙，将弹出 UAC，请点“是”...' -ForegroundColor Yellow
    Start-Process -FilePath 'powershell' -ArgumentList '-ExecutionPolicy','Bypass','-File',(Join-Path $Root 'fw-open-win.ps1') -Verb RunAs | Out-Null
} else {
    & (Join-Path $Root 'fw-open-win.ps1')
}

# ---- 5. 启动后端 (0.0.0.0:8000) ----
$LogDir = Join-Path $Root 'output'; New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$bErr = Join-Path $LogDir 'backend.err.log'
if (-not (Get-NetTCPConnection -LocalPort 8000 -State Listen -ErrorAction SilentlyContinue)) {
    Write-Host '[start] starting backend :8000 ...' -ForegroundColor Cyan
    Start-Process -FilePath 'python' -ArgumentList '-m','uvicorn','backend.app:app','--host','0.0.0.0','--port','8000' `
        -WorkingDirectory $Root -RedirectStandardOutput (Join-Path $LogDir 'backend.log') -RedirectStandardError $bErr -WindowStyle Hidden
}

# ---- 6. 启动前端 (0.0.0.0:5173) ----
if (-not (Get-NetTCPConnection -LocalPort 5173 -State Listen -ErrorAction SilentlyContinue)) {
    Write-Host '[start] starting frontend :5173 (--host) ...' -ForegroundColor Cyan
    Push-Location $Frontend
    Start-Process -FilePath 'npm' -ArgumentList 'run','dev','--','--host' `
        -WorkingDirectory $Frontend -RedirectStandardOutput (Join-Path $LogDir 'frontend.log') -RedirectStandardError (Join-Path $LogDir 'frontend.err.log') -WindowStyle Hidden
    Pop-Location
}

# ---- 7. 等待就绪 + 打印地址 ----
Write-Host '[start] waiting for services...' -ForegroundColor Cyan
$ok = $false
for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Seconds 1
    try { $r = Invoke-WebRequest -UseBasicParsing 'http://127.0.0.1:8000/health' -TimeoutSec 2; if ($r.StatusCode -eq 200) { $ok = $true; break } } catch {}
}
$ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -ne '127.0.0.1' -and $_.IPAddress -notmatch '^169\.254' } | Select-Object -First 1).IPAddress

Write-Host ''
Write-Host '============================================' -ForegroundColor Cyan
Write-Host '  本机打开:  http://localhost:5173/student/login' -ForegroundColor White
if ($ip) {
    Write-Host ("  发给同学(同一校园网):  http://{0}:5173/student/login" -f $ip) -ForegroundColor Green
}
Write-Host '  若同学打不开 → 确认在同一 Wi-Fi/校园网、防火墙已放行，且你的电脑保持开机。' -ForegroundColor DarkGray
Write-Host '============================================' -ForegroundColor Cyan

if ($ok) {
    Start-Process 'http://localhost:5173/student/login'
    Write-Host '[start] done' -ForegroundColor Green
} else {
    Write-Host "[start] 后端未就绪，请检查 $bErr" -ForegroundColor Red
}
