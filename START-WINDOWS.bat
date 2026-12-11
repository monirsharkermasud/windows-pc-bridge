@echo off
setlocal
title Windows PC Bridge - Quick Setup
cd /d "%~dp0"
echo.
echo ==========================================
echo   Windows PC Bridge - Quick Setup
echo ==========================================
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\quick-start.ps1"
if errorlevel 1 (
  echo.
  echo Setup did not finish. Read the error above.
  pause
  exit /b 1
)
echo.
echo Setup command finished. Keep this window open if instructed.
pause
