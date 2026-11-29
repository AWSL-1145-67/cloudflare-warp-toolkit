#!/usr/bin/env bash
# Stop the WARP tunnel started by start-warp.sh
cd "$(dirname "$0")"
pkill -f 'usque-.*socks' 2>/dev/null && echo "[i] socks stopped" || true
pkill -f 'usque-.*http-proxy' 2>/dev/null && echo "[i] http-proxy stopped" || true
echo "[OK] WARP tunnel stopped."
