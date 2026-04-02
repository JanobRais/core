.PHONY: install-elk deploy-pipelines status logs-es logs-ls

# SIEM-CORE papkasi (avtomatik aniqlanadi, yoki argument orqali)
SIEM_CORE ?= ../siem-core

# =============================================================================
# O'rnatish
# =============================================================================
install-elk: ## Elasticsearch + Logstash 9.2.2 ni Ubuntu 24.04 ga o'rnatish
	@chmod +x scripts/install-elk.sh
	@sudo SIEM_CORE_DIR=$(abspath $(SIEM_CORE)) scripts/install-elk.sh

install-custom: ## Maxsus sozlamalar bilan: make install-custom PASS=secret ES_HEAP=8g LS_HEAP=4g
	@chmod +x scripts/install-elk.sh
	@sudo SIEM_CORE_DIR=$(abspath $(SIEM_CORE)) \
		scripts/install-elk.sh \
		--password $(PASS) \
		--heap-es $(ES_HEAP) \
		--heap-ls $(LS_HEAP)

# =============================================================================
# Pipeline yangilash
# =============================================================================
deploy-pipelines: ## Pipeline konfiguratsiyalarni tizimga qo'llash va Logstash qayta ishga tushirish
	@chmod +x scripts/deploy-pipelines.sh
	@sudo scripts/deploy-pipelines.sh --siem-core $(abspath $(SIEM_CORE))

# =============================================================================
# Monitoring
# =============================================================================
status: ## Servislar holatini ko'rish
	@echo "=== Elasticsearch ==="
	@systemctl is-active elasticsearch && echo "  ✅  Running" || echo "  ❌  Stopped"
	@echo "=== Logstash ==="
	@systemctl is-active logstash && echo "  ✅  Running" || echo "  ❌  Stopped"
	@echo "=== Pipelines ==="
	@curl -s http://localhost:9600/_node/pipelines?pretty 2>/dev/null | grep '"id"' \
		|| echo "  (Logstash API javob bermayapti)"

logs-es: ## Elasticsearch live log
	journalctl -u elasticsearch -f --no-pager

logs-ls: ## Logstash live log
	journalctl -u logstash -f --no-pager

help: ## Barcha buyruqlarni ko'rsatish
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'
