#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"

# 1) Penelope listener (persist via tmux)
if ! tmux has-session -t penelope 2>/dev/null; then
  tmux new-session -d -s penelope 'python3 /home/theo/lab-ip/bin/penelope.py -i 0.0.0.0 -p 4444'
fi

# 2) Tunnel that keeps GitHub endpoint current
nohup ./tunnel.sh >/tmp/lab-ip-tunnel.out 2>&1 &
echo "started. listener+Tunnel laufen. Endpoint steht in ip.txt / endpoint.txt (wird nach GitHub gepusht)."
