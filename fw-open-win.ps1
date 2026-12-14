# MindIsle 已安装防火墙放行（需管理员权限）
# 放行 TCP 5173（Vite 前端）与 8000（FastAPI 后端），让同一局域网/校园网的其他电脑可访问。
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ErrorActionPreference = 'Stop'

$pairs = @(
    @{ Name = 'MindIsle-Vite-5173';   Port = 5173 },
    @{ Name = 'MindIsle-Backend-8000'; Port = 8000 }
)

foreach ($r in $pairs) {
    if (-not (Get-NetFirewallRule -DisplayName $r.Name -ErrorAction SilentlyContinue)) {
        New-NetFirewallRule -DisplayName $r.Name -Direction Inbound -Protocol TCP -LocalPort $r.Port -Action Allow -Profile Any | Out-Null
        Write-Host "[fw] 已放行 $($r.Name) (TCP $($r.Port))" -ForegroundColor Green
    } else {
        Write-Host "[fw] 已存在 $($r.Name)，跳过" -ForegroundColor DarkGray
    }
}
Write-Host '[fw] 完成'
