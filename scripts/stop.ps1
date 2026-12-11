Get-CimInstance Win32_Process | Where-Object {
    ($_.Name -eq "python.exe" -and $_.CommandLine -match "agent\\server.py") -or
    ($_.Name -eq "cloudflared.exe" -and $_.CommandLine -match "tunnel.*127.0.0.1:8765")
} | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Write-Host "Windows PC Bridge processes stopped."
