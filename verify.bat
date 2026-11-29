@echo off
REM Self-test: is the WARP tunnel actually working?
REM Uses curl.exe (built into Windows 10/11). ASCII only on purpose.
setlocal
echo.
echo [1/4] ports listening?
powershell -NoProfile -Command "foreach($p in 10808,10809){$c=New-Object System.Net.Sockets.TcpClient;try{$a=$c.BeginConnect('127.0.0.1',$p,$null,$null);$o=$a.AsyncWaitHandle.WaitOne(1500);Write-Host ('  port '+$p+' = '+[bool]($o -and $c.Connected))}catch{Write-Host ('  port '+$p+' = ERR')}finally{$c.Close()}}"
echo.
echo [2/4] exit IP seen by Cloudflare (should be a Cloudflare IP, AS13335):
curl.exe -s -m 15 -x http://127.0.0.1:10809 https://www.cloudflare.com/cdn-cgi/trace 2>nul | findstr /I "ip= colo= loc="
echo.
echo [3/4] blocked sites through the tunnel:
for %%U in ("https://www.google.com/generate_204" "https://www.youtube.com" "https://x.com" "https://github.com" "https://openai.com") do (
  for /f %%C in ('curl.exe -s -o NUL -m 18 -L -x http://127.0.0.1:10809 -w "%%{http_code}" %%U 2^>nul') do echo   %%U = %%C
)
echo.
echo [4/4] SOCKS5 port 10808 also works:
curl.exe -s -o NUL -m 18 -x socks5h://127.0.0.1:10808 -w "  google via SOCKS5 = %{http_code}\n" https://www.google.com/generate_204 2>nul
echo.
echo If the codes above are 200/204, the tunnel is up and working.
echo If they are 000, run start-warp.bat again (and read README.md - HTTP/2 mode does not work).
echo.
pause
