COMPOSE ?= docker compose

.PHONY: init up up-journal down ps logs test avc f2b-error f2b-harmless backlog check ready urls clean

init:
	@test -f .env || cp .env.example .env
	@mkdir -p logs && touch logs/audit.log logs/fail2ban.log logs/app.log

up: init
	$(COMPOSE) up -d
	@$(MAKE) --no-print-directory urls

up-journal: init
	$(COMPOSE) -f compose.yaml -f compose.journal.yaml up -d

down:
	$(COMPOSE) down

ps:
	$(COMPOSE) ps

logs:
	$(COMPOSE) logs -f --tail=50 loki alloy

ready:
	@curl -s 127.0.0.1:3100/ready; echo
	@curl -s 127.0.0.1:12345/-/ready; echo

test:
	./scripts/test-e2e.sh

avc:
	./scripts/demo.sh avc
f2b-error:
	./scripts/demo.sh f2b-error
f2b-harmless:
	./scripts/demo.sh f2b-harmless
backlog:
	./scripts/demo.sh backlog

check:
	$(COMPOSE) run --rm --entrypoint /usr/bin/loki loki -config.file=/etc/loki/config.yaml -verify-config

urls:
	@echo "Grafana : http://127.0.0.1:3000  (see .env)"
	@echo "Loki    : http://127.0.0.1:3100/ready"
	@echo "Alloy UI: http://127.0.0.1:12345"

clean:
	$(COMPOSE) down -v
	rm -f logs/*.log
