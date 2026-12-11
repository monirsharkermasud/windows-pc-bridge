# One-click Quick Tunnel setup for Windows 11.
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

Write-Host "MSM CODEMODE - Windows PC Bridge setup" -ForegroundColor Cyan
Write-Host "Python is installed with Windows Package Manager when missing."
Write-Host "Cloudflare Tunnel is optional; the hosted relay uses an outbound secure connection."
Write-Host ""

if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw "Python is missing and winget was not found. Install Python 3.11+ or Microsoft App Installer, then double-click START-WINDOWS.bat again."
    }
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

Write-Host "Stopping any older Windows PC Bridge instance before updating..." -ForegroundColor Cyan
& (Join-Path $PSScriptRoot "stop.ps1")
Start-Sleep -Seconds 2

Write-Host "Installing project dependencies and creating your private token..." -ForegroundColor Cyan
& (Join-Path $PSScriptRoot "install.ps1")
if ($LASTEXITCODE -ne 0) { throw "Project installation failed." }

Write-Host "Starting the Windows PC Bridge relay..." -ForegroundColor Cyan
& (Join-Path $PSScriptRoot "start.ps1")
if ($LASTEXITCODE -ne 0) { throw "The agent or tunnel did not start successfully." }

Write-Host ""
Write-Host "Setup finished. Use the one-time pairing code shown above in Codex." -ForegroundColor Green
Write-Host "Keep the Windows PC Bridge process running. Never share config.json."
