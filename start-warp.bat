@echo off
REM ==================================================================
REM  Cloudflare WARP tunnel - one-click start (FREE, zero account)
REM  Double-click this file. It auto-registers on first run, then
REM  opens two local proxy ports via QUIC/HTTP3 (NOT HTTP/2).
REM     SOCKS5 : 127.0.0.1:10808
REM     HTTP   : 127.0.0.1:10809
REM  Stop with stop-warp.bat.  Re-register a fresh device with register.bat.
REM ==================================================================
setlocal
cd /d "%~dp0"
set ROOT=%~dp0
set BIN="%ROOT%bin\usque-windows-amd64.exe"
set CFG="%ROOT%warp.json"

if not exist %BIN% (
  echo [X] MISSING bin\usque-windows-amd64.exe -- extract the package fully.
  goto :end
)

if not exist %CFG% (
  echo [i] No warp.json found. Registering a new free WARP device...
  echo     ^(+no email, +no credit card, +no server^)
  %BIN% register -c %CFG% --accept-tos --name warp-toolkit
  if not exist %CFG% (
    echo [X] Registration failed. Check internet, or run register.bat manually.
    goto :end
  )
)

echo [i] Starting WARP over QUIC/HTTP3 ...
echo     SOCKS5  127.0.0.1:10808
echo     HTTP    127.0.0.1:10809
echo     ^(two minimized "usque" windows will appear - keep them open^)
REM  IMPORTANT: default is QUIC/HTTP3. Do NOT add --http2 ; HTTP/2 path is blocked.
start "WARP-SOCKS" /min %BIN% socks -c %CFG% -b 127.0.0.1 -p 10808 --always-reconnect
start "WARP-HTTP"  /min %BIN% http-proxy -c %CFG% -b 127.0.0.1 -p 10809
timeout /t 6 /nobreak >nul
echo.
echo [OK] Running. Set your browser/system proxy to HTTP 127.0.0.1:10809
echo      or run verify.bat to self-test. Close the usque windows / stop-warp.bat to quit.
:end
echo.
pause
