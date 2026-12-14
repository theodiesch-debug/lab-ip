#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
IP=$(hostname -I | awk '{print $1}')
if [ -z "$IP" ]; then
  echo "keine IP gefunden" >&2
  exit 1
fi
printf '%s\n' "$IP" > ip.txt
if git diff --quiet -- ip.txt; then
  exit 0
fi
git add ip.txt
git commit -m "update ip ${IP}" >/dev/null
git push origin main >/dev/null
