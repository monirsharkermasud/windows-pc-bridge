@echo off
setlocal
title Windows PC Bridge - Quick Setup
cd /d "%~dp0"
echo.
echo ==========================================
echo   Windows PC Bridge - Quick Setup
echo ==========================================
echo.
if not exist "%~dp0scripts\quick-start.ps1" (
  echo ERROR: scripts\quick-start.ps1 was not found.
  echo.
  echo Please EXTRACT the entire ZIP archive first.
  echo Do not run this BAT from inside WinRAR or a temporary RAR folder.
  echo Then double-click START-WINDOWS.bat in the extracted folder.
  echo.
  pause
  exit /b 1
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\quick-start.ps1"
if errorlevel 1 (
  echo.
  echo Setup failed. Read the error above and send a screenshot.
  pause
  exit /b 1
)
echo.
echo Setup command completed. Use the one-time pairing code shown in the setup window in Codex.
pause
