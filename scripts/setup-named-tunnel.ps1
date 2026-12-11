$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$ConfigPath = Join-Path $Root "config.json"
if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) { throw "Install cloudflared first." }
if (-not (Test-Path $ConfigPath)) { throw "Run scripts\install.ps1 first." }

$TunnelName = Read-Host "Choose a unique Cloudflare Tunnel name (example: my-pc-bridge)"
$Hostname = (Read-Host "Enter a hostname on a domain in your Cloudflare account (example: pc.example.com)").Trim().ToLowerInvariant()
if ($Hostname -notmatch '^(?=.{1,253}$)[a-z0-9](?:[a-z0-9.-]*[a-z0-9])?$' -or $Hostname.Contains("..")) {
    throw "Invalid hostname."
}
if ($TunnelName -notmatch '^[a-zA-Z0-9_-]{1,64}$') { throw "Tunnel name may contain only letters, digits, underscore and hyphen." }

Write-Host "A browser window will open. Sign in to the Cloudflare account that owns the domain."
& cloudflared tunnel login
if ($LASTEXITCODE -ne 0) { throw "Cloudflare login failed." }

$CreateOutput = (& cloudflared tunnel create $TunnelName 2>&1 | Out-String)
Write-Host $CreateOutput
if ($LASTEXITCODE -ne 0) { throw "Tunnel creation failed. Check whether the name already exists." }
if ($CreateOutput -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
    $TunnelId = $Matches[1]
} else {
    throw "Could not parse the tunnel UUID from cloudflared output."
}

& cloudflared tunnel route dns $TunnelName $Hostname
if ($LASTEXITCODE -ne 0) { throw "DNS route setup failed." }

$CloudflaredDir = Join-Path $env:USERPROFILE ".cloudflared"
$Credentials = Join-Path $CloudflaredDir "$TunnelId.json"
if (-not (Test-Path $Credentials)) { throw "Tunnel credentials were not found at $Credentials." }
$TunnelConfig = Join-Path $CloudflaredDir "windows-pc-bridge-$TunnelId.yml"
$Yaml = @"
tunnel: $TunnelId
credentials-file: "$($Credentials -replace '\\','/')"
ingress:
  - hostname: $Hostname
    service: http://127.0.0.1:8765
  - service: http_status:404
"@
$Yaml | Set-Content -Encoding UTF8 $TunnelConfig

$Settings = Get-Content $ConfigPath -Raw | ConvertFrom-Json
$Settings | Add-Member -NotePropertyName tunnel_mode -NotePropertyValue "named" -Force
$Settings | Add-Member -NotePropertyName tunnel_name -NotePropertyValue $TunnelName -Force
$Settings | Add-Member -NotePropertyName tunnel_hostname -NotePropertyValue $Hostname -Force
$Settings | Add-Member -NotePropertyName tunnel_config -NotePropertyValue $TunnelConfig -Force
$Settings | ConvertTo-Json | Set-Content -Encoding UTF8 $ConfigPath
Write-Host ""
Write-Host "Named Tunnel configured: https://$Hostname/mcp" -ForegroundColor Green
Write-Host "Run scripts\start.ps1 to start the local agent and persistent tunnel."
Write-Host "The hostname remains stable while your domain, tunnel, DNS route and Cloudflare account remain active."
