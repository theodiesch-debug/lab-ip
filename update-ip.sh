#!/usr/bin/env bash
set -u
cd "$(dirname "$0")"

# Ensure tunnel is running (it also publishes endpoint to GitHub).
if ! pgrep -f "/home/theo/lab-ip/tunnel.sh" >/dev/null 2>&1; then
  nohup ./tunnel.sh >/tmp/lab-ip-tunnel.out 2>&1 &
fi

# Fallback: if no endpoint published yet, at least publish IPs.
if [ ! -s ip.txt ]; then
  LAN_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
  PUB_IP=$(curl -4 -sS --max-time 5 https://api.ipify.org 2>/dev/null || true)
  {
    [ -n "$PUB_IP" ] && echo "$PUB_IP"
    [ -n "$LAN_IP" ] && echo "$LAN_IP"
  } > ip.txt
  if ! git diff --quiet -- ip.txt 2>/dev/null; then
    git add ip.txt >/dev/null 2>&1 || true
    git -c user.name="theodiesch-debug" -c user.email="theo.diesch@gmail.com" \
      commit -m "update ip lan=${LAN_IP:-none} pub=${PUB_IP:-none}" >/dev/null 2>&1 || true
    git push origin main >/dev/null 2>&1 || true
  fi
fi
