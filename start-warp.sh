#!/usr/bin/env bash
# Cloudflare WARP tunnel - start (Linux / macOS). FREE, zero account.
# Opens SOCKS5 127.0.0.1:10808 and HTTP 127.0.0.1:10809 over QUIC/HTTP3.
# Usage:  ./start-warp.sh        (foreground, Ctrl-C stops)
#         ./start-warp.sh -d     (background, logs to warp.log)
set -euo pipefail
cd "$(dirname "$0")"
ROOT="$(pwd)"

# --- pick the right prebuilt binary, else download it ---
case "$(uname -s)/$(uname -m)" in
  Linux/x86_64)   A=linux_amd64 ;;
  Linux/aarch64)  A=linux_arm64 ;;
  Darwin/x86_64)  A=darwin_amd64 ;;
  Darwin/arm64)   A=darwin_arm64 ;;
  *) echo "[X] unsupported platform: $(uname -s)/$(uname -m)"; exit 1 ;;
esac
BIN="$ROOT/bin/usque-$A"
VER=4.2.1
if [ ! -x "$BIN" ]; then
  echo "[i] fetching usque v$VER ($A) ..."
  mkdir -p "$ROOT/bin"
  TMP="$(mktemp -d)"
  curl -fL --retry 3 -o "$TMP/a.zip" \
    "https://github.com/Diniboy1123/usque/releases/download/v$VER/usque_${VER}_${A}.zip"
  unzip -o -q "$TMP/a.zip" -d "$TMP/x"
  mv "$(find "$TMP/x" -type f -name 'usque' | head -1)" "$BIN"
  chmod +x "$BIN"; rm -rf "$TMP"
fi

CFG="$ROOT/warp.json"
if [ ! -f "$CFG" ]; then
  echo "[i] no warp.json -> registering a free device (no email / no card / no server)"
  "$BIN" register -c "$CFG" --accept-tos --name "$(uname -s)-$(hostname -s 2>/dev/null || echo host)"
fi

BG=0; [ "${1:-}" = "-d" ] && BG=1
echo "[i] starting WARP over QUIC/HTTP3"
echo "    SOCKS5 127.0.0.1:10808   HTTP 127.0.0.1:10809"
echo "    NOTE: do NOT pass --http2 ; the HTTP/2 path is blocked."
if [ "$BG" = 1 ]; then
  nohup "$BIN" socks      -c "$CFG" -b 127.0.0.1 -p 10808 --always-reconnect >>warp.log 2>&1 &
  nohup "$BIN" http-proxy -c "$CFG" -b 127.0.0.1 -p 10809 >>warp.log 2>&1 &
  echo "[OK] background PIDs: $(jobs -p | tr '\n' ' ')  (log: warp.log ; stop: ./stop-warp.sh)"
else
  "$BIN" socks -c "$CFG" -b 127.0.0.1 -p 10808 --always-reconnect &
  S=$!
  "$BIN" http-proxy -c "$CFG" -b 127.0.0.1 -p 10809 &
  H=$!
  trap 'kill $S $H 2>/dev/null' EXIT INT TERM
  wait
fi
