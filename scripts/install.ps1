$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
if (-not (Get-Command python -ErrorAction SilentlyContinue)) { throw "Python 3.11+ is required. Install from python.org and enable Add Python to PATH." }
if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) { throw "Install cloudflared from Cloudflare's official documentation and reopen PowerShell." }
python -c "import sys; assert sys.version_info >= (3,11), 'Python 3.11+ required'"
if (-not (Test-Path ".venv")) { python -m venv .venv }
& ".venv\Scripts\python.exe" -m pip install --upgrade pip
& ".venv\Scripts\python.exe" -m pip install -r requirements.txt
$Config = Join-Path $Root "config.json"
if (-not (Test-Path $Config)) {
    $Bytes = New-Object byte[] 32
    [System.Security.Cryptography.RandomNumberGenerator]::Fill($Bytes)
    $Token = [Convert]::ToBase64String($Bytes).TrimEnd('=').Replace('+','-').Replace('/','_')
    $Obj = @{ token = $Token; port = 8765; workspace = (Join-Path $env:USERPROFILE "PC-Control-Workspace"); tunnel_mode = "quick" }
    $Obj | ConvertTo-Json | Set-Content -Encoding UTF8 $Config
}
$Sid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
& icacls $Config /inheritance:r /grant:r "*$($Sid):(F)" | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Could not restrict config.json permissions." }
New-Item -ItemType Directory -Force (Join-Path $env:USERPROFILE "PC-Control-Workspace") | Out-Null
Write-Host "Install complete. config.json is restricted to your Windows account. Start with .\scripts\start.ps1"
