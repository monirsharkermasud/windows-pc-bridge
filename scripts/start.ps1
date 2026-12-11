$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
if (-not (Test-Path ".venv\Scripts\python.exe")) { throw "Run install.ps1 first." }
if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) { throw "cloudflared is required and must be on PATH." }
$LogDir = Join-Path $Root "logs"
New-Item -ItemType Directory -Force $LogDir | Out-Null
$Python = Join-Path $Root ".venv\Scripts\python.exe"
Start-Process -FilePath $Python -ArgumentList "agent\server.py" -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $LogDir "agent.out.log") -RedirectStandardError (Join-Path $LogDir "agent.err.log")
Start-Sleep -Seconds 3
Start-Process -FilePath "cloudflared" -ArgumentList "tunnel --no-autoupdate --url http://127.0.0.1:8765" -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $LogDir "tunnel.out.log") -RedirectStandardError (Join-Path $LogDir "tunnel.err.log")
Write-Host "Windows PC Bridge is starting. Wait for the trycloudflare.com URL."
$Found = $null
for ($i=0; $i -lt 30; $i++) {
    Start-Sleep -Seconds 2
    $Log = Get-Content (Join-Path $LogDir "tunnel.err.log") -Raw -ErrorAction SilentlyContinue
    if ($Log -match "https://[a-z0-9-]+\.trycloudflare\.com") { $Found = $Matches[0]; break }
}
if (-not $Found) { Write-Warning "Tunnel URL not detected yet. Check logs\tunnel.err.log" }
else {
    $Config = Get-Content (Join-Path $Root "config.json") -Raw | ConvertFrom-Json
    $ConnectionFile = Join-Path $Root "connection-info.txt"
    @("MCP endpoint: $Found/mcp","Header name: Authorization","Header value: Bearer $($Config.token)","Keep this file private. Quick Tunnel URL may change after restart.") | Set-Content -Encoding UTF8 $ConnectionFile
    Write-Host "MCP endpoint: $Found/mcp" -ForegroundColor Green
    Write-Host "Connection details saved to connection-info.txt (contains your secret token). Keep it private."
}
Write-Host "Processes run in the background. Stop them with .\scripts\stop.ps1"
