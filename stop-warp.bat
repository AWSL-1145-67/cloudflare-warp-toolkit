@echo off
REM Stops the WARP tunnel started by start-warp.bat.
echo [i] Stopping usque ...
taskkill /F /IM usque-windows-amd64.exe >nul 2>&1
taskkill /F /IM usque.exe >nul 2>&1
echo [OK] Done. Proxy ports 10808 / 10809 are now closed.
pause
