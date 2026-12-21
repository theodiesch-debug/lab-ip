#!/usr/bin/env bash
set -u
cd "$(dirname "$0")"
LOG=/tmp/lab-ip-tunnel.log
LOCK=/tmp/lab-ip-tunnel.lock
exec 9>"$LOCK"
if ! flock -n 9; then exit 0; fi

mkdir -p /tmp
while true; do
  OUT=/tmp/pinggy.out
  : > "$OUT"
  ssh -p 443 -R0:localhost:4444 \
    -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    -o ServerAliveInterval=20 -o ServerAliveCountMax=3 \
    -o ExitOnForwardFailure=yes -o ConnectTimeout=15 \
    -T tcp@a.pinggy.io > "$OUT" 2>&1 &
  PID=$!

  # wait for endpoint to appear
  EP=""
  for i in $(seq 1 30); do
    EP=$(grep -aoE 'tcp://[a-zA-Z0-9._-]+:[0-9]+' "$OUT" | head -1 | sed 's#tcp://##')
    if [ -n "$EP" ]; then break; fi
    if ! kill -0 "$PID" 2>/dev/null; then break; fi
    sleep 1
  done

  if [ -n "$EP" ]; then
    # Health-Check: Endpoint muss wirklich zum lokalen Listener durchreichen.
    # (Ein kurzer Connect erzeugt in Penelope ggf. "Invalid shell" - harmlos.)
    HC_OK=0
    EP_HOST="${EP%:*}"; EP_PORT="${EP##*:}"
    for hc in 1 2 3 4 5; do
      if timeout 5 bash -lc "echo >/dev/tcp/${EP_HOST}/${EP_PORT}" 2>/dev/null; then HC_OK=1; break; fi
      sleep 2
    done
    if [ "$HC_OK" -ne 1 ]; then
      echo "$(date -Is) tunnel endpoint not locally reachable ($EP), publishing anyway" >> "$LOG"
    fi

    LAN_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
    PUB_IP=$(curl -4 -sS --max-time 5 https://api.ipify.org 2>/dev/null || true)
    {
      echo "$EP"
      [ -n "$PUB_IP" ] && echo "$PUB_IP"
      [ -n "$LAN_IP" ] && echo "$LAN_IP"
    } > ip.txt
    echo "$EP" > endpoint.txt
    if ! git diff --quiet -- ip.txt endpoint.txt 2>/dev/null; then
      git add ip.txt endpoint.txt >/dev/null 2>&1 || true
      git -c user.name="theodiesch-debug" -c user.email="theo.diesch@gmail.com" \
        commit -m "update endpoint ${EP} lan=${LAN_IP:-none} pub=${PUB_IP:-none}" >/dev/null 2>&1 || true
      git push origin main >/dev/null 2>&1 || true
    fi
    echo "$(date -Is) tunnel up $EP" >> "$LOG"
  else
    echo "$(date -Is) tunnel failed to start" >> "$LOG"
    kill "$PID" 2>/dev/null || true
    wait "$PID" 2>/dev/null || true
    sleep 5
    continue
  fi

  # Nur auf SSH-Prozess achten; lokaler Healthcheck ist zu unzuverlaessig.
  wait "$PID" 2>/dev/null || true
  echo "$(date -Is) tunnel down, restarting" >> "$LOG"
  sleep 5
done
