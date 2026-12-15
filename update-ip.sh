#!/usr/bin/env bash
set -u
cd "$(dirname "$0")"

# Listener sicherstellen
if ! tmux has-session -t penelope 2>/dev/null; then
  tmux new-session -d -s penelope 'python3 /home/theo/lab-ip/bin/penelope.py -i 0.0.0.0 -p 4444' >/dev/null 2>&1 || true
fi

# Tunnel sicherstellen (publiziert Endpoint nach GitHub)
if ! pgrep -f "/home/theo/lab-ip/tunnel.sh" >/dev/null 2>&1; then
  nohup ./tunnel.sh >/tmp/lab-ip-tunnel.out 2>&1 &
fi
