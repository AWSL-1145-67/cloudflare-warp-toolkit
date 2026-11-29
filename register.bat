@echo off
REM Registers a brand-new free WARP device and writes warp.json here.
REM Use this if warp.json is missing, or if you want a fresh/clean device
REM (e.g. the current one got rate-limited). Takes ~2 seconds.
REM +no email  +no credit card  +no server.
setlocal
cd /d "%~dp0"
set BIN="%~dp0bin\usque-windows-amd64.exe"
if not exist %BIN% ( echo [X] bin\usque-windows-amd64.exe missing. & pause & exit /b 1 )
if exist warp.json (
  echo [!] warp.json already exists. It will be overwritten with a NEW device.
  set /p OK=Overwrite? (y/N):
  if /I not "%OK%"=="y" ( echo cancelled. & pause & exit /b 0 )
  del /q warp.json
)
%BIN% register -c "%~dp0warp.json" --accept-tos --name warp-toolkit
if exist warp.json ( echo [OK] New device written to warp.json & start "" /min notepad "%~dp0warp.json" ) else ( echo [X] failed )
pause
