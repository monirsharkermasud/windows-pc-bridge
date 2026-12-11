$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
if (-not (Test-Path ".venv\Scripts\python.exe")) { throw "Run install.ps1 first." }

$LogDir = Join-Path $Root "logs"
New-Item -ItemType Directory -Force $LogDir | Out-Null
$Python = Join-Path $Root ".venv\Scripts\python.exe"
$AgentScript = Join-Path $Root "agent\server.py"
$AgentProcess = Start-Process -FilePath $Python -ArgumentList ('"' + $AgentScript + '"') -WorkingDirectory $Root -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $LogDir "agent.out.log") -RedirectStandardError (Join-Path $LogDir "agent.err.log")
Start-Sleep -Seconds 3
if ($AgentProcess.HasExited) {
    $AgentError = Get-Content (Join-Path $LogDir "agent.err.log") -Raw -ErrorAction SilentlyContinue
    throw "Windows PC Bridge agent stopped during startup. Check logs\agent.err.log. $AgentError"
}
$Config = Get-Content (Join-Path $Root "config.json") -Raw | ConvertFrom-Json
if ($Config.pairing_code) {
    Write-Host "Remote relay: connecting..." -ForegroundColor Cyan
}
if ($Config.tunnel_mode -eq "relay") {
    Write-Host "Remote relay agent started. No cloudflared or domain is required." -ForegroundColor Green
    Write-Host "Pairing code: $($Config.pairing_code)" -ForegroundColor Yellow
    Write-Host "Keep this window open while using Codex."
    exit 0
}
if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) {
    Write-Host "Remote relay runs without cloudflared. Local tunnel skipped."
    Write-Host "Keep this window open. Stop with scripts\\stop.ps1"
    exit 0
}
if ($Config.pairing_code) {
    Write-Host "Pairing code expires after 15 minutes and can be used once."
}
if ($Config.tunnel_mode -eq "named") {
    if (-not $Config.tunnel_name -or -not (Test-Path $Config.tunnel_config)) { throw "Named Tunnel configuration missing. Run scripts\setup-named-tunnel.ps1." }
    $TunnelArgs = "tunnel --config=$($Config.tunnel_config) run $($Config.tunnel_name)"
    Start-Process -FilePath "cloudflared" -ArgumentList $TunnelArgs -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $LogDir "tunnel.out.log") -RedirectStandardError (Join-Path $LogDir "tunnel.err.log")
    $Endpoint = "https://$($Config.tunnel_hostname)/mcp"
    @("MCP endpoint: $Endpoint","Header name: Authorization","Header value: Bearer $($Config.token)","Keep this file private.") | Set-Content -Encoding UTF8 (Join-Path $Root "connection-info.txt")
    Write-Host "Named Tunnel MCP endpoint: $Endpoint" -ForegroundColor Green
    Write-Host "Connection details saved to connection-info.txt (contains your secret token). Keep it private."
} else {
    Start-Process -FilePath "cloudflared" -ArgumentList "tunnel --no-autoupdate --url http://127.0.0.1:8765" -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $LogDir "tunnel.out.log") -RedirectStandardError (Join-Path $LogDir "tunnel.err.log")
    Write-Host "Quick Tunnel is starting. Wait for its temporary trycloudflare.com URL."
    $Found = $null
    for ($i=0; $i -lt 30; $i++) {
        Start-Sleep -Seconds 2
        $Log = Get-Content (Join-Path $LogDir "tunnel.err.log") -Raw -ErrorAction SilentlyContinue
        if ($Log -match "https://[a-z0-9-]+\.trycloudflare\.com") { $Found = $Matches[0]; break }
    }
    if (-not $Found) { Write-Warning "Tunnel URL not detected yet. Check logs\tunnel.err.log" }
    else {
        $Endpoint = "$Found/mcp"
        @("MCP endpoint: $Endpoint","Header name: Authorization","Header value: Bearer $($Config.token)","Keep this file private. Quick Tunnel URL may change after restart.") | Set-Content -Encoding UTF8 (Join-Path $Root "connection-info.txt")
        Write-Host "MCP endpoint: $Endpoint" -ForegroundColor Green
        Write-Host "Connection details saved to connection-info.txt (contains your secret token). Keep it private."
    }
}
Write-Host "Processes run in the background. Stop them with .\scripts\stop.ps1"
