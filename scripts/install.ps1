$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
if (-not (Get-Command python -ErrorAction SilentlyContinue)) { throw "Python 3.11+ is required. Install from python.org and enable Add Python to PATH." }
python -c "import sys; assert sys.version_info >= (3,11), 'Python 3.11+ required'"
if (-not (Test-Path ".venv")) { python -m venv .venv }
& ".venv\Scripts\python.exe" -m pip install --upgrade pip
if ($LASTEXITCODE -ne 0) { throw "pip upgrade failed." }
& ".venv\Scripts\python.exe" -m pip install -r requirements.txt
if ($LASTEXITCODE -ne 0) { throw "Python dependency installation failed." }
$Config = Join-Path $Root "config.json"
if (-not (Test-Path $Config)) {
    $Bytes = New-Object byte[] 32
    # Create()/GetBytes() works on Windows PowerShell 5.1 as well as PowerShell 7.
    $Rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try { $Rng.GetBytes($Bytes) } finally { $Rng.Dispose() }
    $Token = [Convert]::ToBase64String($Bytes).TrimEnd('=').Replace('+','-').Replace('/','_')
    $Obj = @{ token = $Token; port = 8765; workspace = (Join-Path $env:USERPROFILE "PC-Control-Workspace"); tunnel_mode = "quick" }
    $Obj | ConvertTo-Json | Set-Content -Encoding UTF8 $Config
}
# Migrate existing installations without replacing the existing local token or agent secret.
$Existing = Get-Content $Config -Raw | ConvertFrom-Json
$Changed = $false
if (-not $Existing.relay_url) {
    $Existing | Add-Member -NotePropertyName relay_url -NotePropertyValue "https://windows-pc-bridge-relay.windowspcbridge.workers.dev" -Force
    $Changed = $true
}
if (-not $Existing.tunnel_mode -or $Existing.tunnel_mode -ne "relay") {
    $Existing | Add-Member -NotePropertyName tunnel_mode -NotePropertyValue "relay" -Force
    $Changed = $true
}
if (-not $Existing.agent_secret) {
    $AgentBytes = New-Object byte[] 32
    $Rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try { $Rng.GetBytes($AgentBytes) } finally { $Rng.Dispose() }
    $Existing | Add-Member -NotePropertyName agent_secret -NotePropertyValue ([Convert]::ToBase64String($AgentBytes).TrimEnd('=').Replace('+','-').Replace('/','_')) -Force
    $Changed = $true
}
if (-not $Existing.pairing_code) {
    $CodeBytes = New-Object byte[] 12
    $Rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try { $Rng.GetBytes($CodeBytes) } finally { $Rng.Dispose() }
    $PairingCode = -join ($CodeBytes | ForEach-Object { "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"[[int]$_ % 32] })
    $Existing | Add-Member -NotePropertyName pairing_code -NotePropertyValue $PairingCode -Force
    $Changed = $true
}
if ($Changed) { $Existing | ConvertTo-Json | Set-Content -Encoding UTF8 $Config }
$Sid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
& icacls $Config /inheritance:r /grant:r "*$($Sid):(F)" | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Could not restrict config.json permissions." }
New-Item -ItemType Directory -Force (Join-Path $env:USERPROFILE "PC-Control-Workspace") | Out-Null
Write-Host "Install complete. config.json is restricted to your Windows account. Start with .\scripts\start.ps1 (Cloudflare Tunnel is optional for the remote relay)."
