# One-click Quick Tunnel setup for Windows 11.
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

Write-Host "Windows PC Bridge quick setup" -ForegroundColor Cyan
Write-Host "Python is installed with Windows Package Manager when missing."
Write-Host "cloudflared uses Cloudflare's official standalone executable (no MSI/admin install)."
Write-Host ""

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw "winget was not found. Install 'App Installer' from Microsoft Store, restart Windows Terminal, then run START-WINDOWS.bat again."
}

if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    Write-Host "Installing Python 3.12..." -ForegroundColor Yellow
    winget install --id Python.Python.3.12 --exact --scope user --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { throw "Python installation failed (winget exit code $LASTEXITCODE)." }
}

# Refresh PATH in this PowerShell process after winget installs.
$env:PATH = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User") + ";" + $env:PATH
$PythonRoots = @(
    (Join-Path $env:LOCALAPPDATA "Programs\Python"),
    (Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Links")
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

# Install Cloudflare's official standalone binary in the current user's profile.
# This avoids MSI error 1603 and does not require administrator privileges.
if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) {
    $BinDir = Join-Path $env:LOCALAPPDATA "WindowsPCBridge\bin"
    $CloudflaredExe = Join-Path $BinDir "cloudflared.exe"
    New-Item -ItemType Directory -Force -Path $BinDir | Out-Null
    if (-not (Test-Path $CloudflaredExe)) {
        Write-Host "Downloading the official Cloudflare cloudflared executable..." -ForegroundColor Yellow
        $DownloadUrl = "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe"
        Invoke-WebRequest -Uri $DownloadUrl -OutFile $CloudflaredExe
    }
    if (-not (Test-Path $CloudflaredExe) -or (Get-Item $CloudflaredExe).Length -lt 1MB) {
        throw "The cloudflared download is missing or incomplete. Delete '$CloudflaredExe' and run setup again."
    }
    $env:PATH = $BinDir + ";" + $env:PATH
    $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if (($UserPath -split ";") -notcontains $BinDir) {
        $NewUserPath = if ([string]::IsNullOrWhiteSpace($UserPath)) { $BinDir } else { $UserPath.TrimEnd(";") + ";" + $BinDir }
        [Environment]::SetEnvironmentVariable("Path", $NewUserPath, "User")
    }
}

if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) {
    $BinDir = Join-Path $env:LOCALAPPDATA "WindowsPCBridge\bin"
    if (Test-Path (Join-Path $BinDir "cloudflared.exe")) { $env:PATH = $BinDir + ";" + $env:PATH }
}
if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) {
    throw "cloudflared is not available. Check your internet connection and run START-WINDOWS.bat again."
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
