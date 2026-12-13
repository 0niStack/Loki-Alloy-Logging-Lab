#!/usr/bin/env bash
# Generates demo log lines in ./logs. Usage: scripts/demo.sh avc|f2b-error|f2b-harmless|backlog
set -euo pipefail
cd "$(dirname "$0")/.."
now=$(date +%s)
case "${1:-}" in
  avc)
    echo "type=AVC msg=audit($(date +%s.%3N):$RANDOM): avc:  denied  { create } for pid=4242 comm=\"useradd\" name=\".bash_logout\" scontext=system_u:system_r:useradd_t:s0 tcontext=system_u:object_r:var_lib_t:s0 tclass=file permissive=0" >> logs/audit.log
    echo "AVC (permissive=0) written -> alert 'SELinux blocked something' fires within ~1-2 min" ;;
  f2b-error)
    echo "$(date -u '+%F %T,000') fail2ban.actions        [812]: ERROR   Failed to execute ban jail 'sshd' action 'nftables' info" >> logs/fail2ban.log
    echo "fail2ban ERROR written -> alert 'fail2ban reports errors' fires" ;;
  f2b-harmless)
    echo "$(date -u '+%F %T,000') fail2ban.filter         [812]: ERROR   KeyError('/var/log/pods/ns_pod_uid/c/0.log')" >> logs/fail2ban.log
    echo "harmless KeyError written -> must NOT alert (excluded in the rule)" ;;
  backlog)
    # 2-hour-old lines: with timestamp extraction they land 2h in the past and do NOT trigger alerts
    old=$((now-7200))
    echo "$(date -u -d "@$old" '+%F %T,000') fail2ban.actions        [812]: ERROR   OLD backlog line (2h ago)" >> logs/fail2ban.log
    echo "type=AVC msg=audit($old.123:1): avc:  denied  { read } for pid=1 comm=\"old\" permissive=0" >> logs/audit.log
    echo "2h-old backlog written -> look in Grafana Explore: timestamps are 2h ago, no alert" ;;
  *) echo "usage: $0 avc|f2b-error|f2b-harmless|backlog"; exit 1 ;;
esac
