# loki-alloy-lab

Lab version of the "Loki and Grafana Alloy" deep dive: one searchable place for logs next to Grafana,
with the same ideas the article uses.

| Article idea | Where in this lab |
|---|---|
| Index labels, not words | `alloy/config.alloy` (labels: `job`, `host`, `container`, `service`) |
| Single-binary Loki, TSDB v13, 14 days, compactor really deletes | `loki/config.yaml` |
| Alloy collector with 3 sources (+ optional journal) | `alloy/config.alloy`, `alloy/journal.alloy.optional` |
| Timestamp taken from the line, not from read time | `loki.process "files"` |
| Datasource + alert rules provisioned | `grafana/provisioning/` |
| End-to-end marker test | `make test` |

## Layout

```
loki-alloy-lab/
├── compose.yaml                 # loki, alloy, grafana, loglab (demo app)
├── compose.journal.yaml         # optional override: host systemd journal
├── .env.example
├── Makefile
├── loki/config.yaml
├── alloy/config.alloy
├── alloy/journal.alloy.optional
├── grafana/provisioning/
│   ├── datasources/loki.yaml
│   └── alerting/log-alerts.yaml # 5 alert rules
├── loglab/gen.sh                # demo app writing info/error lines
├── scripts/demo.sh              # makes fake AVC / fail2ban / backlog lines
├── scripts/test-e2e.sh          # marker -> Loki
└── logs/                        # audit.log, fail2ban.log, app.log (read by Alloy)
```

## Run

```bash
make up          # creates .env, starts everything
make ready       # Loki + Alloy ready?
make test        # end-to-end marker test
```

Open Grafana at http://127.0.0.1:3000 (user/password from `.env`) -> Explore -> datasource **Loki**.

Podman: `make up COMPOSE="podman compose"` works for Loki/Grafana; the Docker source of Alloy needs the
Podman socket mounted at `/var/run/docker.sock` (`systemctl --user enable --now podman.socket`).

## Try the queries

```logql
{job="docker", service="loglab"}
{job="docker", service="loglab"} |~ "(?i)error"
sum(count_over_time({job="docker", service="loglab"} |~ "(?i)error" [15m]))
{job="audit"} |= "type=AVC" |= "permissive=0"
```

## Demo the alerts

```bash
make avc            # fake SELinux denial       -> "SELinux blocked something"
make f2b-error      # fake fail2ban error       -> "fail2ban reports errors"
make f2b-harmless   # KeyError(/var/log/pods/)  -> must NOT alert
make backlog        # 2h-old lines              -> timestamps 2h ago, no alert
```

Alerts are evaluated every minute; watch them in Grafana -> Alerting -> Alert rules (folder "Log alerts").
No contact point is configured, so Grafana's default email (not set up) is used. Add one under
Alerting -> Contact points to receive mails/Telegram.

`make backlog` shows the point of the timestamp stage: remove the `stage.timestamp` blocks in
`alloy/config.alloy`, `make down && docker volume rm loki-alloy-lab_alloy-data`, repeat, and the old
lines are stamped "now" and the alerts fire.

## Optional: host journal (Linux only)

```bash
make up-journal
```
Adds `{job="journal"}` with labels `unit`, `level`, `transport` (kernel messages incl. OOM killer).
Needs a persistent journal (`/var/log/journal`). Enables the "Kernel OOM killer" rule.

## Cheat sheet

| Symptom | Command |
|---|---|
| Ready? | `make ready` |
| Logs of a source missing | `curl -sG 127.0.0.1:3100/loki/api/v1/query --data-urlencode 'query=sum(count_over_time({job="docker"}[10m]))'` |
| Alloy errors | `docker compose logs alloy` |
| Loki config valid? | `make check` |
| Disk usage | `docker compose exec loki du -sh /loki` |
| Which stream is large? | `topk(10, sum by (container) (count_over_time({job="docker"}[1h])))` |
| Times off by hours | Grafana shows browser time zone, files here are UTC |

## Notes

- Labels must have few values. Never make user names, IPs or request IDs labels; filter them in the query.
- Alloy keeps read positions in the `alloy-data` volume; deleting it re-reads all files (duplicates).
- Lines older than 168h are rejected by Loki (`reject_old_samples_max_age`).
- Hardening: in this lab Alloy runs as root to reach the Docker socket. On a real host run it as the `alloy`
  user with only `AmbientCapabilities=CAP_DAC_READ_SEARCH` in a systemd drop-in, as described in the article.
- Cleanup: `make down` (keeps data) or `make clean` (removes volumes and demo logs).
