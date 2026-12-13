#!/usr/bin/env bash
# End-to-end test: write a unique marker into a watched file, then poll Loki until it shows up.
set -euo pipefail
cd "$(dirname "$0")/.."
marker="e2e-marker-$(date +%s)-$RANDOM"
echo "$(date -u +%FT%TZ) level=info msg=\"$marker\"" >> logs/app.log
echo "wrote marker: $marker"
for i in $(seq 1 30); do
  res=$(curl -sG http://127.0.0.1:3100/loki/api/v1/query_range \
        --data-urlencode "query={job=\"app\"} |= \"$marker\"" \
        --data-urlencode "since=10m" || true)
  if echo "$res" | grep -q "$marker"; then
    echo "OK: marker found in Loki after ~${i}s"; exit 0
  fi
  sleep 1
done
echo "FAIL: marker not found in Loki (check: make logs)"; exit 1
