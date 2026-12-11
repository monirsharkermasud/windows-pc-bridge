# One-click Quick Tunnel setup for Windows 11.
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

Write-Host "Windows PC Bridge quick setup" -ForegroundColor Cyan
Write-Host "This installs Python and cloudflared using Windows Package Manager when missing."
Write-Host "A Windows administrator approval may be requested for cloudflared."
Write-Host ""

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw "winget was not found. Install 'App Installer' from Microsoft Store, restart Windows Terminal, then run START-WINDOWS.bat again."
}

if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    Write-Host "Installing Python 3.12..." -ForegroundColor Yellow
    winget install --id Python.Python.3.12 --exact --scope user --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { throw "Python installation failed (winget exit code $LASTEXITCODE)." }
}

if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) {
    Write-Host "Installing Cloudflare cloudflared..." -ForegroundColor Yellow
    winget install --id Cloudflare.cloudflared --exact --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { throw "cloudflared installation failed (winget exit code $LASTEXITCODE). If prompted, approve the Windows installer." }
}

# Refresh PATH in this PowerShell process after winget installs.
$env:PATH = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User") + ";" + $env:PATH
$PythonRoots = @(
    (Join-Path $env:LOCALAPPDATA "Programs\Python"),
    (Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Links"),
    (Join-Path $env:ProgramFiles "cloudflared"),
    (Join-Path ${env:ProgramFiles(x86)} "cloudflared")
)
foreach ($Base in $PythonRoots) {
    if (Test-Path $Base) {
        $env:PATH += ";" + $Base
        if ($Base -like "*Programs\Python") {
            Get-ChildItem $Base -Directory -ErrorAction SilentlyContinue | ForEach-Object {
                $env:PATH += ";" + $_.FullName + ";" + (Join-Path $_.FullName "Scripts")
            }
        }
    }
}

if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    throw "Python was installed but is not available in this session. Close this window, open a new terminal, and run START-WINDOWS.bat again."
}
if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) {
    $CloudflaredExe = @(
        (Join-Path ${env:ProgramFiles(x86)} "cloudflared\cloudflared.exe"),
        (Join-Path $env:ProgramFiles "cloudflared\cloudflared.exe"),
        (Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Links\cloudflared.exe")
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if ($CloudflaredExe) { $env:PATH += ";" + (Split-Path $CloudflaredExe -Parent) }
}
if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) {
    throw "cloudflared was installed but could not be found. Reopen PowerShell and run START-WINDOWS.bat again."
}

Write-Host "Installing project dependencies and creating your private token..." -ForegroundColor Cyan
& (Join-Path $PSScriptRoot "install.ps1")
if ($LASTEXITCODE -ne 0) { throw "Project installation failed." }

Write-Host "Starting the local agent and Cloudflare Quick Tunnel..." -ForegroundColor Cyan
& (Join-Path $PSScriptRoot "start.ps1")
if ($LASTEXITCODE -ne 0) { throw "The agent or tunnel did not start successfully." }

Write-Host ""
Write-Host "Setup finished. Check connection-info.txt in the project folder." -ForegroundColor Green
Write-Host "The file contains a secret bearer token. Never share it publicly."
Write-Host "Quick Tunnel URLs are temporary and can change after restarting."
