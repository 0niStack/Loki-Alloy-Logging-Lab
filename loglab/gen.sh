#!/bin/sh
i=0
while true; do
  i=$((i+1))
  echo "$(date -u +%FT%TZ) level=info msg=\"request handled\" n=$i"
  if [ $((i % 10)) -eq 0 ]; then
    echo "$(date -u +%FT%TZ) level=error msg=\"upstream timeout\" n=$i"
  fi
  sleep 3
done
